extends Node2D

## Minimal self-contained Godot 4 greybox dungeon probe.
## Controls:
## - Move: Arrow keys or WASD
## - Stick Attack: Space (or custom InputMap action `attack_action`)
## - Active Skills (stubs): Q, E, R (or custom InputMap actions)
## - Return to Shop: F9 or Esc (res://src/greybox/main.tscn)

signal skill_triggered(slot_key: String, skill_id: String)
signal loot_collected(item_id: String, gold_awarded: int)

const SHOP_SCENE_PATH := "res://src/greybox/main.tscn"
const VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const ARENA_RECT := Rect2(120.0, 100.0, 912.0, 456.0)

const MOVE_SPEED := 260.0
const ADVENTURER_SIZE := Vector2(36.0, 36.0)
const FLOOR_Z_INDEX := -2
const PET_LENS_Z_INDEX := -1
const ADVENTURER_Z_INDEX := 2
const HUD_Z_INDEX := 10
const ATTACK_DURATION := 0.2
const ATTACK_COOLDOWN := 0.26
const STICK_LENGTH := 48.0
const STICK_THICKNESS := 10.0

@export var adventurer_texture: Texture2D:
	set(value):
		adventurer_texture = value
		_rebuild_adventurer_visual()

@export var adventurer_visual_override: Node2D:
	set(value):
		adventurer_visual_override = value
		_rebuild_adventurer_visual()

## Logical rig height and scale slot so taller/shorter adventurers keep the lens grounded under feet.
@export_range(16.0, 128.0, 1.0) var adventurer_height: float = 36.0:
	set(value):
		adventurer_height = maxf(16.0, value)
		_sync_adventurer_rig_metrics()
		_rebuild_adventurer_visual()

@export var adventurer_rig_scale: Vector2 = Vector2.ONE:
	set(value):
		adventurer_rig_scale = Vector2(maxf(0.25, value.x), maxf(0.25, value.y))
		_sync_adventurer_rig_metrics()

## Optional externally assigned weapon/hitbox node for future weapon swaps.
@export var attack_node: Node2D:
	set(value):
		attack_node = value
		_bind_attack_node()

@export var pet_mask_override: Texture2D
@export var pet_lens_material_override: ShaderMaterial
@export var pet_force_fallback: bool = false
## Grounded feet/hip offset behind-and-below the adventurer (x sign trails behind facing direction).
@export var pet_feet_offset: Vector2 = Vector2(-24.0, 8.0):
	set(value):
		pet_feet_offset = value
		_update_pet_follow_offset()

## Auto-pickup radius around the chameleon pet rig (and adventurer).
@export_range(16.0, 180.0, 2.0) var loot_pickup_radius: float = 54.0
@export var loot_gold_value: int = 15
@export var loot_item_id: String = "mat_slime_gel"

## Swappable InputMap action hooks (fallback to Space / Q / E / R when not defined in project.godot).
@export var attack_action: StringName = &"dungeon_attack"
@export var skill_q_action: StringName = &"dungeon_skill_q"
@export var skill_e_action: StringName = &"dungeon_skill_e"
@export var skill_r_action: StringName = &"dungeon_skill_r"

var facing_dir: Vector2 = Vector2.RIGHT
var _trail_side: float = -1.0
var attack_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var attack_hit_registered: bool = false
var dummy_hits: int = 0
var dummy_flash_timer: float = 0.0
var loot_gold: int = 0
var loot_items: int = 0
var _last_hint_text: String = ""
var _loot_drops: Array[Dictionary] = []
var _skill_slots: Dictionary = {}

var _adventurer_node: Node2D
var _adventurer_visual_slot: Node2D
var _feet_anchor: Node2D
var _adv_tag_label: Label
var _facing_pip: ColorRect
var _attack_pivot: Node2D
var _active_attack_node: Node2D
var _chameleon_pet: ChameleonPetRig

var _dummy_pos := Vector2(760.0, 328.0)
var _dummy_size := Vector2(44.0, 44.0)
var _dummy_rect: ColorRect
var _hud_label: Label
var _hint_label: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	_init_skill_slots()
	_build_scene()
	_sync_adventurer_rig_metrics()
	_rebuild_adventurer_visual()
	_bind_attack_node()
	_setup_chameleon_pet()
	spawn_loot_drop(Vector2(540.0, 260.0))
	spawn_loot_drop(Vector2(610.0, 410.0))
	_refresh_hud("Move with WASD/Arrows. Press Space to punch, Q/E/R for skills, walk near loot to auto-pickup.")


func _process(delta: float) -> void:
	_update_movement(delta)
	_update_attack(delta)
	_update_skill_cooldowns(delta)
	_update_loot_pickups()
	if dummy_flash_timer > 0.0:
		dummy_flash_timer = maxf(0.0, dummy_flash_timer - delta)
		if _dummy_rect != null:
			_dummy_rect.color = Color.WHITE if dummy_flash_timer > 0.0 else Color(0.7, 0.7, 0.7)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			var kc := key_event.keycode
			var pkc := key_event.physical_keycode
			if kc == KEY_F9 or pkc == KEY_F9 or kc == KEY_ESCAPE or pkc == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				get_tree().change_scene_to_file(SHOP_SCENE_PATH)
				return

	if _is_action_or_key_pressed(event, attack_action, KEY_SPACE):
		get_viewport().set_input_as_handled()
		_trigger_stick_attack()
		return

	for slot_key in ["Q", "E", "R"]:
		var slot: Dictionary = _skill_slots.get(slot_key, {})
		if slot.is_empty():
			continue
		if _is_action_or_key_pressed(event, slot["action"], int(slot["fallback_key"])):
			get_viewport().set_input_as_handled()
			_try_trigger_skill(slot_key)
			return


func configure_skill_slot(slot_key: String, skill_id: String, cooldown_sec: float, action_name: StringName = &"") -> void:
	if not _skill_slots.has(slot_key):
		return
	var slot: Dictionary = _skill_slots[slot_key]
	slot["id"] = skill_id
	slot["cooldown"] = maxf(0.1, cooldown_sec)
	if not action_name.is_empty():
		slot["action"] = action_name
	_refresh_hud(_last_hint_text)


func spawn_loot_drop(world_pos: Vector2, item_id: String = "", gold_value: int = -1) -> Node2D:
	var clamped_pos := Vector2(
		clampf(world_pos.x, ARENA_RECT.position.x + 24.0, ARENA_RECT.end.x - 24.0),
		clampf(world_pos.y, ARENA_RECT.position.y + 24.0, ARENA_RECT.end.y - 24.0)
	)
	var drop_root := Node2D.new()
	drop_root.name = "LootDrop"
	drop_root.position = clamped_pos
	drop_root.z_index = 0

	var diamond := Polygon2D.new()
	diamond.color = Color.WHITE
	diamond.polygon = PackedVector2Array([
		Vector2(0.0, -8.0),
		Vector2(8.0, 0.0),
		Vector2(0.0, 8.0),
		Vector2(-8.0, 0.0),
	])
	drop_root.add_child(diamond)

	var core := Polygon2D.new()
	core.color = Color.BLACK
	core.polygon = PackedVector2Array([
		Vector2(0.0, -3.0),
		Vector2(3.0, 0.0),
		Vector2(0.0, 3.0),
		Vector2(-3.0, 0.0),
	])
	drop_root.add_child(core)

	add_child(drop_root)
	var resolved_id := item_id if not item_id.is_empty() else loot_item_id
	var resolved_gold := gold_value if gold_value >= 0 else loot_gold_value
	_loot_drops.append({
		"node": drop_root,
		"item_id": resolved_id,
		"gold": resolved_gold,
	})
	return drop_root


func set_adventurer_visual(custom_visual: Node2D) -> void:
	adventurer_visual_override = custom_visual


func set_adventurer_rig_metrics(height: float, rig_scale: Vector2 = Vector2.ONE) -> void:
	adventurer_height = height
	adventurer_rig_scale = rig_scale


func set_attack_node(custom_attack: Node2D) -> void:
	attack_node = custom_attack


func _update_movement(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0

	if dir != Vector2.ZERO:
		dir = dir.normalized()
		facing_dir = dir
		if absf(dir.x) > 0.1:
			_trail_side = -signf(dir.x)
			_update_pet_follow_offset()
		var next_pos := _adventurer_node.position + dir * MOVE_SPEED * delta
		var half_w := (ADVENTURER_SIZE.x * adventurer_rig_scale.x) * 0.5
		var half_h := _get_effective_adventurer_height() * 0.5
		next_pos.x = clampf(next_pos.x, ARENA_RECT.position.x + half_w + 6.0, ARENA_RECT.end.x - half_w - 6.0)
		next_pos.y = clampf(next_pos.y, ARENA_RECT.position.y + half_h + 6.0, ARENA_RECT.end.y - half_h - 6.0)
		_adventurer_node.position = next_pos
		_update_facing_visuals()


func _update_facing_visuals() -> void:
	if _facing_pip != null:
		_facing_pip.position = facing_dir * 14.0 - Vector2(3.0, 3.0)
	if _attack_pivot != null and attack_timer <= 0.0:
		_attack_pivot.rotation = facing_dir.angle()


func _trigger_stick_attack() -> void:
	if attack_cooldown_timer > 0.0:
		return
	attack_timer = ATTACK_DURATION
	attack_cooldown_timer = ATTACK_COOLDOWN
	attack_hit_registered = false
	_attack_pivot.rotation = facing_dir.angle()
	if _active_attack_node != null:
		_active_attack_node.visible = true
	_check_stick_hit()
	_refresh_hud("Stick poke! (%.2fs hitbox)" % ATTACK_DURATION)


func _update_attack(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - delta)
		_check_stick_hit()
		if attack_timer <= 0.0 and _active_attack_node != null:
			_active_attack_node.visible = false


func _check_stick_hit() -> void:
	if attack_hit_registered:
		return
	var stick_tip := _adventurer_node.position + facing_dir * (ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.6)
	var dummy_bounds := Rect2(_dummy_pos - _dummy_size * 0.5, _dummy_size).grow(18.0)
	if dummy_bounds.has_point(stick_tip):
		attack_hit_registered = true
		dummy_hits += 1
		dummy_flash_timer = 0.14
		var drop_offset := Vector2(randf_range(-56.0, 56.0), randf_range(-44.0, 44.0))
		if drop_offset.length() < 28.0:
			drop_offset = Vector2(-48.0, 28.0)
		spawn_loot_drop(_dummy_pos + drop_offset)
		_refresh_hud("Hit DUMMY (%d)! Loot dropped nearby." % dummy_hits)


func _init_skill_slots() -> void:
	_skill_slots = {
		"Q": {
			"id": "skill_lv10_stub",
			"action": skill_q_action,
			"fallback_key": KEY_Q,
			"cooldown": 4.0,
			"timer": 0.0,
		},
		"E": {
			"id": "skill_lv20_stub",
			"action": skill_e_action,
			"fallback_key": KEY_E,
			"cooldown": 8.0,
			"timer": 0.0,
		},
		"R": {
			"id": "skill_lv30_stub",
			"action": skill_r_action,
			"fallback_key": KEY_R,
			"cooldown": 14.0,
			"timer": 0.0,
		},
	}


func _is_action_or_key_pressed(event: InputEvent, action_name: StringName, fallback_key: int) -> bool:
	if not action_name.is_empty() and InputMap.has_action(action_name):
		return event.is_action_pressed(action_name)
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			return key_event.keycode == fallback_key or key_event.physical_keycode == fallback_key
	return false


func _try_trigger_skill(slot_key: String) -> void:
	var slot: Dictionary = _skill_slots[slot_key]
	var remaining := float(slot.get("timer", 0.0))
	var skill_id := str(slot.get("id", slot_key))
	if remaining > 0.0:
		_refresh_hud("Skill [%s] cooling down (%.1fs)." % [slot_key, remaining])
		return
	slot["timer"] = float(slot.get("cooldown", 4.0))
	_on_skill_stub_triggered(slot_key, skill_id)
	skill_triggered.emit(slot_key, skill_id)
	_refresh_hud("Skill [%s] triggered (%s) — CD %.1fs." % [slot_key, skill_id, float(slot["cooldown"])])


## Extension point: plug concrete Mercenary/Archer/Mage/Thief skill behavior here later.
func _on_skill_stub_triggered(_slot_key: String, _skill_id: String) -> void:
	pass


func _update_skill_cooldowns(delta: float) -> void:
	var any_active := false
	for slot_key in _skill_slots.keys():
		var slot: Dictionary = _skill_slots[slot_key]
		var t := float(slot.get("timer", 0.0))
		if t > 0.0:
			slot["timer"] = maxf(0.0, t - delta)
			any_active = true
	if any_active:
		_refresh_hud(_last_hint_text)


func _update_loot_pickups() -> void:
	if _loot_drops.is_empty():
		return
	var pet_pos := _chameleon_pet.global_position if is_instance_valid(_chameleon_pet) else _adventurer_node.global_position
	var adv_pos := _adventurer_node.global_position
	for i in range(_loot_drops.size() - 1, -1, -1):
		var drop: Dictionary = _loot_drops[i]
		var drop_node: Node2D = drop.get("node") as Node2D
		if not is_instance_valid(drop_node):
			_loot_drops.remove_at(i)
			continue
		var d_pos := drop_node.global_position
		if d_pos.distance_to(pet_pos) <= loot_pickup_radius or d_pos.distance_to(adv_pos) <= loot_pickup_radius:
			var item_id := str(drop.get("item_id", loot_item_id))
			var gold_amt := int(drop.get("gold", loot_gold_value))
			loot_items += 1
			loot_gold += gold_amt
			if is_instance_valid(_chameleon_pet):
				_chameleon_pet.trigger_loot_pickup(item_id)
			loot_collected.emit(item_id, gold_amt)
			drop_node.queue_free()
			_loot_drops.remove_at(i)
			_refresh_hud("Auto-picked %s (+%dg)! Loot: %d | Gold: %dg" % [item_id, gold_amt, loot_items, loot_gold])


func _format_skill_state(slot_key: String) -> String:
	var t := float(_skill_slots.get(slot_key, {}).get("timer", 0.0))
	return "RDY" if t <= 0.0 else "%.1fs" % t


func _setup_chameleon_pet() -> void:
	_chameleon_pet = ChameleonPetRig.new()
	_chameleon_pet.name = "PygmyLeafChameleon"
	_chameleon_pet.z_index = PET_LENS_Z_INDEX
	if pet_mask_override != null:
		_chameleon_pet.mask_texture = pet_mask_override
	if pet_lens_material_override != null:
		_chameleon_pet.lens_material = pet_lens_material_override
	_chameleon_pet.force_fallback = pet_force_fallback
	_chameleon_pet.set_follow_target(_feet_anchor, _get_grounded_pet_offset())
	_chameleon_pet.set_follow_bounds(ARENA_RECT, 22.0)
	add_child(_chameleon_pet)


func _get_effective_adventurer_height() -> float:
	return maxf(16.0, adventurer_height * adventurer_rig_scale.y)


func _get_grounded_pet_offset() -> Vector2:
	return Vector2(_trail_side * absf(pet_feet_offset.x), pet_feet_offset.y)


func _update_pet_follow_offset() -> void:
	if _chameleon_pet != null:
		_chameleon_pet.follow_offset = _get_grounded_pet_offset()


func _sync_adventurer_rig_metrics() -> void:
	var half_h := _get_effective_adventurer_height() * 0.5
	if _adventurer_visual_slot != null:
		_adventurer_visual_slot.scale = adventurer_rig_scale
	if _feet_anchor != null:
		_feet_anchor.position = Vector2(0.0, half_h)
	if _adv_tag_label != null:
		_adv_tag_label.position = Vector2(-28.0, half_h + 4.0)
	_update_pet_follow_offset()


func _rebuild_adventurer_visual() -> void:
	if _adventurer_visual_slot == null:
		return
	for child in _adventurer_visual_slot.get_children():
		child.queue_free()

	if adventurer_visual_override != null:
		if adventurer_visual_override.get_parent() != null:
			adventurer_visual_override.get_parent().remove_child(adventurer_visual_override)
		_adventurer_visual_slot.add_child(adventurer_visual_override)
		return

	if adventurer_texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = adventurer_texture
		_adventurer_visual_slot.add_child(sprite)
		return

	var box_size := Vector2(ADVENTURER_SIZE.x, adventurer_height)
	var body := ColorRect.new()
	body.color = Color.WHITE
	body.position = -box_size * 0.5
	body.size = box_size
	_adventurer_visual_slot.add_child(body)

	var core := ColorRect.new()
	core.color = Color.BLACK
	core.position = Vector2(-6.0, -6.0)
	core.size = Vector2(12.0, 12.0)
	_adventurer_visual_slot.add_child(core)


func _bind_attack_node() -> void:
	if _attack_pivot == null:
		return
	for child in _attack_pivot.get_children():
		child.queue_free()

	if attack_node != null:
		if attack_node.get_parent() != null:
			attack_node.get_parent().remove_child(attack_node)
		_active_attack_node = attack_node
		_active_attack_node.visible = false
		_attack_pivot.add_child(_active_attack_node)
		return

	var stick_area := Area2D.new()
	stick_area.name = "StickAttackHitbox"
	stick_area.position = Vector2(ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.5, 0.0)
	stick_area.visible = false

	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(STICK_LENGTH, STICK_THICKNESS)
	shape_node.shape = rect_shape
	stick_area.add_child(shape_node)

	var stick_vis := ColorRect.new()
	stick_vis.color = Color.WHITE
	stick_vis.position = Vector2(-STICK_LENGTH * 0.5, -STICK_THICKNESS * 0.5)
	stick_vis.size = Vector2(STICK_LENGTH, STICK_THICKNESS)
	stick_area.add_child(stick_vis)

	_active_attack_node = stick_area
	_attack_pivot.add_child(_active_attack_node)


func _refresh_hud(hint_text: String) -> void:
	_last_hint_text = hint_text
	var pet_mode := "FALLBACK" if (_chameleon_pet != null and _chameleon_pet.is_using_fallback()) else "REFRACT"
	_hud_label.text = "DUNGEON  |  GOLD: %d  |  LOOT: %d  |  HITS: %d  |  Q:%s E:%s R:%s  |  LENS: %s" % [
		loot_gold,
		loot_items,
		dummy_hits,
		_format_skill_state("Q"),
		_format_skill_state("E"),
		_format_skill_state("R"),
		pet_mode,
	]
	_hint_label.text = "%s  [WASD/Arrows: Move | Space: Stick | Q/E/R: Skills | F9/Esc: Shop]" % hint_text


func _build_scene() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.position = Vector2.ZERO
	bg.size = VIEWPORT_SIZE
	bg.z_index = FLOOR_Z_INDEX
	add_child(bg)

	var arena_border := ColorRect.new()
	arena_border.color = Color(0.28, 0.28, 0.28)
	arena_border.position = ARENA_RECT.position - Vector2(2.0, 2.0)
	arena_border.size = ARENA_RECT.size + Vector2(4.0, 4.0)
	arena_border.z_index = FLOOR_Z_INDEX
	add_child(arena_border)

	var arena_fill := ColorRect.new()
	arena_fill.color = Color.BLACK
	arena_fill.position = ARENA_RECT.position
	arena_fill.size = ARENA_RECT.size
	arena_fill.z_index = FLOOR_Z_INDEX
	add_child(arena_fill)

	# Subtle monochrome reference grid so chameleon lens refraction is visible in greybox
	for gx in range(int(ARENA_RECT.position.x) + 64, int(ARENA_RECT.end.x), 64):
		var vline := ColorRect.new()
		vline.color = Color(0.12, 0.12, 0.12)
		vline.position = Vector2(float(gx), ARENA_RECT.position.y)
		vline.size = Vector2(1.0, ARENA_RECT.size.y)
		vline.z_index = FLOOR_Z_INDEX
		add_child(vline)
	for gy in range(int(ARENA_RECT.position.y) + 64, int(ARENA_RECT.end.y), 64):
		var hline := ColorRect.new()
		hline.color = Color(0.12, 0.12, 0.12)
		hline.position = Vector2(ARENA_RECT.position.x, float(gy))
		hline.size = Vector2(ARENA_RECT.size.x, 1.0)
		hline.z_index = FLOOR_Z_INDEX
		add_child(hline)

	# Minimal target dummy block for stick poke feedback
	_dummy_rect = ColorRect.new()
	_dummy_rect.color = Color(0.7, 0.7, 0.7)
	_dummy_rect.position = _dummy_pos - _dummy_size * 0.5
	_dummy_rect.size = _dummy_size
	add_child(_dummy_rect)

	var dummy_lbl := _make_label("DUMMY", Vector2(_dummy_pos.x - 40.0, _dummy_pos.y + 28.0), Vector2(80.0, 20.0), 13)
	dummy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dummy_lbl)

	# Adventurer root (always renders above chameleon lens pet) + swappable visual & feet anchor
	_adventurer_node = Node2D.new()
	_adventurer_node.name = "Adventurer"
	_adventurer_node.position = Vector2(360.0, 328.0)
	_adventurer_node.z_index = ADVENTURER_Z_INDEX
	add_child(_adventurer_node)

	_adventurer_visual_slot = Node2D.new()
	_adventurer_visual_slot.name = "VisualSlot"
	_adventurer_node.add_child(_adventurer_visual_slot)

	_feet_anchor = Node2D.new()
	_feet_anchor.name = "FeetAnchor"
	_adventurer_node.add_child(_feet_anchor)

	_facing_pip = ColorRect.new()
	_facing_pip.color = Color(0.65, 0.65, 0.65)
	_facing_pip.size = Vector2(6.0, 6.0)
	_adventurer_node.add_child(_facing_pip)

	_attack_pivot = Node2D.new()
	_attack_pivot.name = "AttackPivot"
	_adventurer_node.add_child(_attack_pivot)

	_adv_tag_label = _make_label("ADV", Vector2(-28.0, ADVENTURER_SIZE.y * 0.5 + 4.0), Vector2(56.0, 20.0), 13)
	_adv_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_adventurer_node.add_child(_adv_tag_label)

	_update_facing_visuals()

	# Top HUD & Bottom Hint
	_hud_label = _make_label("", Vector2(24.0, 26.0), Vector2(1104.0, 48.0), 18)
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_label.z_index = HUD_Z_INDEX
	add_child(_hud_label)

	_hint_label = _make_label("", Vector2(24.0, 566.0), Vector2(1104.0, 56.0), 14)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.z_index = HUD_Z_INDEX
	add_child(_hint_label)


func _make_label(text_value: String, pos: Vector2, rect_size: Vector2, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.position = pos
	lbl.size = rect_size
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", font_size)
	return lbl
