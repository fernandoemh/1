extends Node2D

## Minimal self-contained Godot 4 greybox dungeon probe.
## Controls:
## - Move: Arrow keys or WASD
## - Stick Attack: Space (or custom InputMap action `attack_action`)
## - Active Skills (stubs): Q, E, R (or custom InputMap actions)
## - Return to Shop: F9 or Esc (res://src/greybox/main.tscn)

signal skill_triggered(slot_key: String, skill_id: String)
signal loot_collected(item_id: String, gold_awarded: int)
signal monster_defeated(monster_index: int, death_pos: Vector2)

const SHOP_SCENE_PATH := "res://src/greybox/main.tscn"
const VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const ARENA_RECT := Rect2(120.0, 100.0, 912.0, 456.0)

const MOVE_SPEED := 260.0
const ADVENTURER_SIZE := Vector2(36.0, 36.0)
const MONSTER_SIZE := Vector2(38.0, 38.0)
const FLOOR_Z_INDEX := -2
const PET_LENS_Z_INDEX := -1
const MONSTER_Z_INDEX := 1
const ADVENTURER_Z_INDEX := 2
const HUD_Z_INDEX := 10
const ATTACK_DURATION := 0.2
const ATTACK_COOLDOWN := 0.26
const STICK_LENGTH := 48.0
const STICK_THICKNESS := 10.0
const PET_TOAST_DURATION := 1.4
const PET_TOAST_FADE_DURATION := 0.35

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

## Pet-gremlin loot homing & pickup settings.
@export_range(8.0, 48.0, 2.0) var loot_pickup_radius: float = 24.0
@export_range(32.0, 420.0, 4.0) var gremlin_aggro_radius: float = 220.0
@export_range(60.0, 600.0, 10.0) var gremlin_speed: float = 310.0
@export var loot_gold_value: int = 15
@export var loot_item_id: String = "mat_slime_gel"
@export var pet_treasure_toasts: Array[String] = [
	"Oh! Shiny!",
	"Ooh, sparkle!",
	"Mine? Mine!",
	"*excited tippy-taps*",
	"Glint spotted!",
	"Ooooh, loot!",
	"Treasure!!",
	"*periscope eyes lock on*",
	"Finders keepers!",
	"My precious!",
	"A fine addition to my collection.",
]

## Swappable InputMap action hooks (fallback to Space / Q / E / R when not defined in project.godot).
@export var attack_action: StringName = &"dungeon_attack"
@export var skill_q_action: StringName = &"dungeon_skill_q"
@export var skill_e_action: StringName = &"dungeon_skill_e"
@export var skill_r_action: StringName = &"dungeon_skill_r"

## Thief kit configuration (Passive: Sticky Fingers, Q: Dash Cut, E: Tease & Sidestep shade, R: Curtain Call).
@export_range(1.0, 1.5, 0.05) var thief_passive_speed_mult: float = 1.15
@export var thief_passive_gold_bonus: int = 5
@export_range(1, 10, 1) var shade_max_hits: int = 3
@export_range(0.5, 10.0, 0.25) var shade_duration: float = 3.0
@export_range(0.25, 2.0, 0.05) var shade_damage_mult: float = 1.0
@export var curtain_call_radius: float = 175.0
@export var curtain_call_damage: int = 2
@export var curtain_call_steal_gold: int = 20

## Swappable greybox monster configuration.
@export var monster_scene_override: PackedScene
@export var monster_texture_override: Texture2D
@export_range(1, 4, 1) var monster_count: int = 2
@export_range(1, 20, 1) var monster_max_hp: int = 3
@export_range(10.0, 180.0, 2.0) var monster_speed: float = 52.0
@export_range(0.0, 120.0, 2.0) var monster_knockback_distance: float = 34.0
@export_range(0.5, 15.0, 0.5) var monster_respawn_cooldown: float = 3.0

var facing_dir: Vector2 = Vector2.RIGHT
var _trail_side: float = -1.0
var attack_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var _attack_hit_monsters: Dictionary = {}
var monsters_defeated: int = 0
var loot_gold: int = 0
var loot_items: int = 0
var _loot_bob_time: float = 0.0
var _pet_toast_timer: float = 0.0
var _last_toast_index: int = -1
var _toasted_loot_target: Node2D
var _last_hint_text: String = ""
var _loot_drops: Array[Dictionary] = []
var _monsters: Array[Dictionary] = []
var _skill_slots: Dictionary = {}
var _active_shade: Dictionary = {}

var _adventurer_node: Node2D
var _adventurer_visual_slot: Node2D
var _feet_anchor: Node2D
var _adv_tag_label: Label
var _facing_pip: ColorRect
var _attack_pivot: Node2D
var _active_attack_node: Node2D
var _chameleon_pet: ChameleonPetRig
var _pet_toast_label: Label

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
	_spawn_monsters()
	spawn_loot_drop(Vector2(540.0, 260.0))
	_refresh_hud("WASD/Arrows: Move | Space: Stick punch cubes | Q/E/R: Skills | Walk near loot to auto-pickup.")


func _process(delta: float) -> void:
	_update_movement(delta)
	_update_attack(delta)
	_update_thief_shade(delta)
	_update_monsters(delta)
	_update_skill_cooldowns(delta)
	_update_loot_pickups(delta)
	_update_pet_toast(delta)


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

	var visual_holder := Node2D.new()
	visual_holder.name = "Visual"
	drop_root.add_child(visual_holder)

	var cube := ColorRect.new()
	cube.color = Color.WHITE
	cube.position = Vector2(-7.0, -7.0)
	cube.size = Vector2(14.0, 14.0)
	visual_holder.add_child(cube)

	var core := ColorRect.new()
	core.color = Color.BLACK
	core.position = Vector2(-3.0, -3.0)
	core.size = Vector2(6.0, 6.0)
	visual_holder.add_child(core)

	add_child(drop_root)
	var resolved_id := item_id if not item_id.is_empty() else loot_item_id
	var resolved_gold := gold_value if gold_value >= 0 else loot_gold_value
	_loot_drops.append({
		"node": drop_root,
		"visual": visual_holder,
		"bob_phase": randf() * TAU,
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
		var next_pos := _adventurer_node.position + dir * (MOVE_SPEED * thief_passive_speed_mult) * delta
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
	_attack_hit_monsters.clear()
	_attack_pivot.rotation = facing_dir.angle()
	if _active_attack_node != null:
		_active_attack_node.visible = true
	if not _check_stick_hit():
		_refresh_hud("Stick punch! (%.2fs hitbox)" % ATTACK_DURATION)


func _update_attack(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - delta)
		_check_stick_hit()
		if attack_timer <= 0.0 and _active_attack_node != null:
			_active_attack_node.visible = false


func _check_stick_hit() -> bool:
	var hit_any := false
	var stick_mid := _adventurer_node.position + facing_dir * (ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.4)
	var stick_tip := _adventurer_node.position + facing_dir * (ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.85)
	for i in range(_monsters.size()):
		if _attack_hit_monsters.has(i):
			continue
		var m: Dictionary = _monsters[i]
		if not bool(m.get("alive", false)):
			continue
		var m_node: Node2D = m["node"] as Node2D
		var bounds := Rect2(m_node.position - MONSTER_SIZE * 0.5, MONSTER_SIZE).grow(12.0)
		if bounds.has_point(stick_mid) or bounds.has_point(stick_tip):
			_attack_hit_monsters[i] = true
			hit_any = true
			_damage_monster(i, 1, facing_dir)
	return hit_any


func _spawn_monsters() -> void:
	for m in _monsters:
		var node: Node2D = m.get("node") as Node2D
		if is_instance_valid(node):
			node.queue_free()
	_monsters.clear()

	var spawn_points := [
		Vector2(740.0, 240.0),
		Vector2(820.0, 416.0),
		Vector2(660.0, 328.0),
		Vector2(870.0, 280.0),
	]
	for i in range(clampi(monster_count, 1, spawn_points.size())):
		var home: Vector2 = spawn_points[i]
		var m_root := Node2D.new()
		m_root.name = "CubeMonster_%d" % (i + 1)
		m_root.position = home
		m_root.z_index = MONSTER_Z_INDEX
		add_child(m_root)

		var visual_rect: ColorRect = null
		if monster_scene_override != null:
			var inst := monster_scene_override.instantiate()
			if inst is Node2D:
				m_root.add_child(inst)
		elif monster_texture_override != null:
			var spr := Sprite2D.new()
			spr.texture = monster_texture_override
			m_root.add_child(spr)
		else:
			visual_rect = ColorRect.new()
			visual_rect.color = Color(0.68, 0.68, 0.68)
			visual_rect.position = -MONSTER_SIZE * 0.5
			visual_rect.size = MONSTER_SIZE
			m_root.add_child(visual_rect)

			var eye_l := ColorRect.new()
			eye_l.color = Color.BLACK
			eye_l.position = Vector2(-9.0, -7.0)
			eye_l.size = Vector2(5.0, 5.0)
			m_root.add_child(eye_l)

			var eye_r := ColorRect.new()
			eye_r.color = Color.BLACK
			eye_r.position = Vector2(4.0, -7.0)
			eye_r.size = Vector2(5.0, 5.0)
			m_root.add_child(eye_r)

		var hp_lbl := _make_label("CUBE %d/%d" % [monster_max_hp, monster_max_hp], Vector2(-46.0, MONSTER_SIZE.y * 0.5 + 3.0), Vector2(92.0, 20.0), 12)
		hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m_root.add_child(hp_lbl)

		_monsters.append({
			"node": m_root,
			"visual": visual_rect,
			"hp_label": hp_lbl,
			"home_pos": home,
			"hp": monster_max_hp,
			"alive": true,
			"wander_dir": _random_wander_dir(),
			"wander_timer": randf_range(1.2, 2.4),
			"flash_timer": 0.0,
			"knockback_vel": Vector2.ZERO,
			"respawn_timer": 0.0,
		})


func _random_wander_dir() -> Vector2:
	var angle := randf() * TAU
	return Vector2(cos(angle), sin(angle))


func _damage_monster(index: int, amount: int, hit_dir: Vector2) -> void:
	var m: Dictionary = _monsters[index]
	var m_node: Node2D = m["node"] as Node2D
	var hp_lbl: Label = m["hp_label"] as Label
	var new_hp := maxi(0, int(m["hp"]) - amount)
	m["hp"] = new_hp
	m["flash_timer"] = 0.14
	var kb_dir := hit_dir.normalized() if hit_dir.length() > 0.01 else Vector2.RIGHT
	m["knockback_vel"] = kb_dir * (monster_knockback_distance / 0.12)

	if new_hp <= 0:
		var death_pos := m_node.position
		m["alive"] = false
		m["respawn_timer"] = monster_respawn_cooldown
		m["knockback_vel"] = Vector2.ZERO
		m_node.visible = false
		monsters_defeated += 1
		var drop_count := randi_range(1, 2)
		for d in range(drop_count):
			var jitter := Vector2.ZERO if drop_count == 1 else Vector2(-14.0 + float(d) * 28.0, randf_range(-10.0, 10.0))
			spawn_loot_drop(death_pos + jitter)
		monster_defeated.emit(index, death_pos)
		_refresh_hud("Defeated CUBE %d! Dropped %d loot cube(s); respawns in %.1fs." % [index + 1, drop_count, monster_respawn_cooldown])
	else:
		hp_lbl.text = "CUBE %d/%d" % [new_hp, monster_max_hp]
		_refresh_hud("Hit CUBE %d (%d/%d HP)!" % [index + 1, new_hp, monster_max_hp])


func _update_monsters(delta: float) -> void:
	var half := MONSTER_SIZE * 0.5
	var min_x := ARENA_RECT.position.x + half.x + 8.0
	var max_x := ARENA_RECT.end.x - half.x - 8.0
	var min_y := ARENA_RECT.position.y + half.y + 8.0
	var max_y := ARENA_RECT.end.y - half.y - 8.0

	for m in _monsters:
		var m_node: Node2D = m["node"] as Node2D
		if not bool(m["alive"]):
			var r_timer := float(m["respawn_timer"]) - delta
			m["respawn_timer"] = r_timer
			if r_timer <= 0.0:
				m["alive"] = true
				m["hp"] = monster_max_hp
				m["flash_timer"] = 0.0
				m["knockback_vel"] = Vector2.ZERO
				m["wander_dir"] = _random_wander_dir()
				m["wander_timer"] = randf_range(1.2, 2.4)
				m_node.position = Vector2(
					clampf((m["home_pos"] as Vector2).x, min_x, max_x),
					clampf((m["home_pos"] as Vector2).y, min_y, max_y)
				)
				(m["hp_label"] as Label).text = "CUBE %d/%d" % [monster_max_hp, monster_max_hp]
				var vis: ColorRect = m["visual"] as ColorRect
				if vis != null:
					vis.color = Color(0.68, 0.68, 0.68)
				m_node.visible = true
			continue

		var flash := float(m["flash_timer"])
		if flash > 0.0:
			flash = maxf(0.0, flash - delta)
			m["flash_timer"] = flash
		var vis_rect: ColorRect = m["visual"] as ColorRect
		if vis_rect != null:
			vis_rect.color = Color.WHITE if flash > 0.0 else Color(0.68, 0.68, 0.68)

		var w_timer := float(m["wander_timer"]) - delta
		var w_dir: Vector2 = m["wander_dir"] as Vector2
		if _is_shade_active():
			var shade_node: Node2D = _active_shade["node"] as Node2D
			var to_shade := shade_node.position - m_node.position
			if to_shade.length() <= 240.0 and to_shade.length() > 6.0:
				w_dir = to_shade.normalized()
				m["wander_dir"] = w_dir
		elif w_timer <= 0.0:
			w_dir = _random_wander_dir()
			m["wander_dir"] = w_dir
			w_timer = randf_range(1.4, 2.6)
		m["wander_timer"] = w_timer

		var kb: Vector2 = m["knockback_vel"] as Vector2
		var next_pos := m_node.position + (w_dir * monster_speed + kb) * delta
		if next_pos.x <= min_x or next_pos.x >= max_x:
			w_dir.x = -w_dir.x
			m["wander_dir"] = w_dir
		if next_pos.y <= min_y or next_pos.y >= max_y:
			w_dir.y = -w_dir.y
			m["wander_dir"] = w_dir
		m_node.position = Vector2(clampf(next_pos.x, min_x, max_x), clampf(next_pos.y, min_y, max_y))
		m["knockback_vel"] = kb.move_toward(Vector2.ZERO, (monster_knockback_distance / 0.12) * 8.0 * delta)


func _init_skill_slots() -> void:
	_skill_slots = {
		"Q": {
			"id": "thief_dash_cut",
			"action": skill_q_action,
			"fallback_key": KEY_Q,
			"cooldown": 4.0,
			"timer": 0.0,
		},
		"E": {
			"id": "thief_tease_sidestep",
			"action": skill_e_action,
			"fallback_key": KEY_E,
			"cooldown": 6.0,
			"timer": 0.0,
		},
		"R": {
			"id": "thief_curtain_call",
			"action": skill_r_action,
			"fallback_key": KEY_R,
			"cooldown": 12.0,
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
	var summary := _on_skill_stub_triggered(slot_key, skill_id)
	skill_triggered.emit(slot_key, skill_id)
	if not summary.is_empty():
		_refresh_hud(summary)
	else:
		_refresh_hud("Skill [%s] triggered (%s) — CD %.1fs." % [slot_key, skill_id, float(slot["cooldown"])])


## Extension point: concrete Thief skills (Q: Dash Cut, E: Tease & Sidestep shade, R: Curtain Call).
func _on_skill_stub_triggered(slot_key: String, _skill_id: String) -> String:
	match slot_key:
		"Q":
			return _execute_thief_dash_cut()
		"E":
			return _execute_thief_tease_sidestep()
		"R":
			return _execute_thief_curtain_call()
	return ""


func _execute_thief_dash_cut() -> String:
	var start_pos := _adventurer_node.position
	var dash_dir := facing_dir.normalized() if facing_dir.length() > 0.01 else Vector2.RIGHT
	var target_pos := _clamp_adventurer_pos(start_pos + dash_dir * 110.0)
	var hits := 0
	for i in range(_monsters.size()):
		var m: Dictionary = _monsters[i]
		if not bool(m.get("alive", false)):
			continue
		var m_pos: Vector2 = (m["node"] as Node2D).position
		var closest := Geometry2D.get_closest_point_to_segment(m_pos, start_pos, target_pos)
		if m_pos.distance_to(closest) <= MONSTER_SIZE.x * 0.9:
			_damage_monster(i, 1, dash_dir)
			hits += 1
	_adventurer_node.position = target_pos
	_update_facing_visuals()
	return "Dash Cut [Q]! Dashed & hit %d cube(s)." % hits


func _execute_thief_tease_sidestep() -> String:
	var pre_dash_pos := _adventurer_node.position
	var pre_dash_facing := facing_dir.normalized() if facing_dir.length() > 0.01 else Vector2.RIGHT
	var sidestep_dir := Vector2(-pre_dash_facing.y, pre_dash_facing.x)
	var next_pos := _clamp_adventurer_pos(pre_dash_pos + sidestep_dir * 86.0)
	if next_pos.distance_to(pre_dash_pos) < 32.0:
		next_pos = _clamp_adventurer_pos(pre_dash_pos - sidestep_dir * 86.0)
	_adventurer_node.position = next_pos
	_update_facing_visuals()
	_spawn_thief_shade(pre_dash_pos, pre_dash_facing)
	return "Tease & Sidestep [E]! Shade decoy active (%d hits / %.1fs)." % [shade_max_hits, shade_duration]


func _execute_thief_curtain_call() -> String:
	var origin := _adventurer_node.position
	var hits := 0
	var total_stolen := 0
	for i in range(_monsters.size()):
		var m: Dictionary = _monsters[i]
		if not bool(m.get("alive", false)):
			continue
		var m_node: Node2D = m["node"] as Node2D
		if m_node.position.distance_to(origin) <= curtain_call_radius:
			var push_dir := (m_node.position - origin).normalized()
			var steal_amt := curtain_call_steal_gold + thief_passive_gold_bonus
			loot_gold += steal_amt
			total_stolen += steal_amt
			spawn_loot_drop(m_node.position + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0)))
			_damage_monster(i, curtain_call_damage, push_dir)
			hits += 1
	return "Curtain Call [R]! Hit %d cube(s), stole +%dg." % [hits, total_stolen]


func _clamp_adventurer_pos(pos: Vector2) -> Vector2:
	var half_w := (ADVENTURER_SIZE.x * adventurer_rig_scale.x) * 0.5
	var half_h := _get_effective_adventurer_height() * 0.5
	return Vector2(
		clampf(pos.x, ARENA_RECT.position.x + half_w + 6.0, ARENA_RECT.end.x - half_w - 6.0),
		clampf(pos.y, ARENA_RECT.position.y + half_h + 6.0, ARENA_RECT.end.y - half_h - 6.0)
	)


func _is_shade_active() -> bool:
	return not _active_shade.is_empty() and is_instance_valid(_active_shade.get("node"))


func _despawn_thief_shade() -> void:
	if _active_shade.has("node") and is_instance_valid(_active_shade["node"]):
		(_active_shade["node"] as Node2D).queue_free()
	_active_shade.clear()


func _spawn_thief_shade(spawn_pos: Vector2, shade_facing: Vector2) -> void:
	_despawn_thief_shade()

	var shade_root := Node2D.new()
	shade_root.name = "ThiefShadeDecoy"
	shade_root.position = spawn_pos
	shade_root.z_index = MONSTER_Z_INDEX
	add_child(shade_root)

	var visual_slot := Node2D.new()
	visual_slot.name = "ShadeVisualSlot"
	visual_slot.scale = adventurer_rig_scale
	visual_slot.modulate = Color(0.62, 0.78, 0.92, 0.55)
	shade_root.add_child(visual_slot)

	if adventurer_visual_override != null:
		var dup := adventurer_visual_override.duplicate()
		if dup is Node2D:
			visual_slot.add_child(dup)
	elif adventurer_texture != null:
		var spr := Sprite2D.new()
		spr.texture = adventurer_texture
		visual_slot.add_child(spr)
	else:
		var box_size := Vector2(ADVENTURER_SIZE.x, adventurer_height)
		var body := ColorRect.new()
		body.color = Color.WHITE
		body.position = -box_size * 0.5
		body.size = box_size
		visual_slot.add_child(body)

		var core := ColorRect.new()
		core.color = Color.BLACK
		core.position = Vector2(-6.0, -6.0)
		core.size = Vector2(12.0, 12.0)
		visual_slot.add_child(core)

	var attack_pivot := Node2D.new()
	attack_pivot.name = "ShadeAttackPivot"
	attack_pivot.rotation = shade_facing.angle()
	shade_root.add_child(attack_pivot)

	var stick_vis := ColorRect.new()
	stick_vis.color = Color(0.75, 0.88, 1.0, 0.7)
	stick_vis.position = Vector2(ADVENTURER_SIZE.x * 0.5, -STICK_THICKNESS * 0.5)
	stick_vis.size = Vector2(STICK_LENGTH, STICK_THICKNESS)
	stick_vis.visible = false
	attack_pivot.add_child(stick_vis)

	var half_h := _get_effective_adventurer_height() * 0.5
	var shade_lbl := _make_label("SHADE %d/%d" % [shade_max_hits, shade_max_hits], Vector2(-46.0, half_h + 4.0), Vector2(92.0, 20.0), 12)
	shade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shade_root.add_child(shade_lbl)

	_active_shade = {
		"node": shade_root,
		"visual_slot": visual_slot,
		"attack_pivot": attack_pivot,
		"stick_vis": stick_vis,
		"label": shade_lbl,
		"facing": shade_facing,
		"hits_left": shade_max_hits,
		"duration_left": shade_duration,
		"attack_timer": 0.0,
		"cooldown_timer": 0.0,
		"hit_invuln": 0.0,
		"hit_monsters": {},
	}


func _update_thief_shade(delta: float) -> void:
	if not _is_shade_active():
		return

	var duration_left := float(_active_shade["duration_left"]) - delta
	_active_shade["duration_left"] = duration_left
	if duration_left <= 0.0 or int(_active_shade["hits_left"]) <= 0:
		_despawn_thief_shade()
		_refresh_hud("Thief shade decoy dissipated.")
		return

	var shade_node: Node2D = _active_shade["node"] as Node2D
	var stick_vis: ColorRect = _active_shade["stick_vis"] as ColorRect
	var shade_facing: Vector2 = _active_shade["facing"] as Vector2

	# Sync shade attack cadence to player ATTACK_COOLDOWN / ATTACK_DURATION
	var cd := maxf(0.0, float(_active_shade["cooldown_timer"]) - delta)
	var atk_t := maxf(0.0, float(_active_shade["attack_timer"]) - delta)
	_active_shade["cooldown_timer"] = cd
	_active_shade["attack_timer"] = atk_t

	if cd <= 0.0:
		_active_shade["cooldown_timer"] = ATTACK_COOLDOWN
		_active_shade["attack_timer"] = ATTACK_DURATION
		(_active_shade["hit_monsters"] as Dictionary).clear()
		atk_t = ATTACK_DURATION
		stick_vis.visible = true

	if atk_t > 0.0:
		_check_shade_stick_hit(shade_node.position, shade_facing)
	else:
		stick_vis.visible = false

	# Monsters bumping the teased shade reduce hits_left (max_hits = 3)
	var invuln := maxf(0.0, float(_active_shade["hit_invuln"]) - delta)
	_active_shade["hit_invuln"] = invuln
	if invuln <= 0.0:
		for m in _monsters:
			if not bool(m.get("alive", false)):
				continue
			var m_node: Node2D = m["node"] as Node2D
			if m_node.position.distance_to(shade_node.position) <= (ADVENTURER_SIZE.x + MONSTER_SIZE.x) * 0.45:
				var hits_left := int(_active_shade["hits_left"]) - 1
				_active_shade["hits_left"] = hits_left
				_active_shade["hit_invuln"] = 0.4
				(_active_shade["label"] as Label).text = "SHADE %d/%d" % [hits_left, shade_max_hits]
				if hits_left <= 0:
					_despawn_thief_shade()
					_refresh_hud("Thief shade decoy shattered after %d hits!" % shade_max_hits)
					return
				break


func _check_shade_stick_hit(shade_pos: Vector2, shade_facing: Vector2) -> void:
	var hit_map: Dictionary = _active_shade["hit_monsters"] as Dictionary
	var stick_mid := shade_pos + shade_facing * (ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.4)
	var stick_tip := shade_pos + shade_facing * (ADVENTURER_SIZE.x * 0.5 + STICK_LENGTH * 0.85)
	var dmg := maxi(1, int(round(1.0 * shade_damage_mult)))
	for i in range(_monsters.size()):
		if hit_map.has(i):
			continue
		var m: Dictionary = _monsters[i]
		if not bool(m.get("alive", false)):
			continue
		var m_node: Node2D = m["node"] as Node2D
		var bounds := Rect2(m_node.position - MONSTER_SIZE * 0.5, MONSTER_SIZE).grow(12.0)
		if bounds.has_point(stick_mid) or bounds.has_point(stick_tip):
			hit_map[i] = true
			_damage_monster(i, dmg, shade_facing)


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


func _update_loot_pickups(delta: float) -> void:
	_loot_bob_time += delta
	var has_pet := is_instance_valid(_chameleon_pet)
	if _loot_drops.is_empty():
		_toasted_loot_target = null
		if has_pet:
			_chameleon_pet.clear_loot_target()
		return

	var adv_pos := _adventurer_node.global_position
	var pet_pos := _chameleon_pet.global_position if has_pet else adv_pos
	var anchor_pos := _feet_anchor.global_position if is_instance_valid(_feet_anchor) else adv_pos
	var nearest_aggro_drop: Node2D = null
	var nearest_dist := INF

	for i in range(_loot_drops.size() - 1, -1, -1):
		var drop: Dictionary = _loot_drops[i]
		var drop_node: Node2D = drop.get("node") as Node2D
		if not is_instance_valid(drop_node):
			_loot_drops.remove_at(i)
			continue

		var vis: Node2D = drop.get("visual") as Node2D
		if is_instance_valid(vis):
			vis.position.y = sin(_loot_bob_time * 4.5 + float(drop.get("bob_phase", 0.0))) * 2.5

		if not has_pet and drop_node.global_position.distance_to(adv_pos) <= loot_pickup_radius:
			_collect_loot_drop_at(i)
			continue

		if has_pet:
			var d_pos := drop_node.global_position
			var dist_pet := d_pos.distance_to(pet_pos)
			var dist_anchor := d_pos.distance_to(anchor_pos)
			if dist_pet <= gremlin_aggro_radius or dist_anchor <= gremlin_aggro_radius:
				if dist_pet < nearest_dist:
					nearest_dist = dist_pet
					nearest_aggro_drop = drop_node

	if has_pet:
		_chameleon_pet.update_loot_targets(_loot_drops)
		if nearest_aggro_drop == null:
			_toasted_loot_target = null
		elif nearest_aggro_drop != _toasted_loot_target:
			_toasted_loot_target = nearest_aggro_drop
			_show_pet_treasure_toast()


func _show_pet_treasure_toast() -> void:
	if _pet_toast_label == null or pet_treasure_toasts.is_empty():
		return
	var idx := randi() % pet_treasure_toasts.size()
	if pet_treasure_toasts.size() > 1 and idx == _last_toast_index:
		idx = (idx + 1) % pet_treasure_toasts.size()
	_last_toast_index = idx
	_pet_toast_label.text = pet_treasure_toasts[idx]
	_pet_toast_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_pet_toast_label.visible = true
	_pet_toast_timer = PET_TOAST_DURATION
	_position_pet_toast()


func _update_pet_toast(delta: float) -> void:
	if _pet_toast_label == null or _pet_toast_timer <= 0.0:
		return
	_pet_toast_timer = maxf(0.0, _pet_toast_timer - delta)
	_position_pet_toast()
	if _pet_toast_timer <= 0.0:
		_pet_toast_label.text = ""
		_pet_toast_label.visible = false
	elif _pet_toast_timer < PET_TOAST_FADE_DURATION:
		_pet_toast_label.modulate.a = clampf(_pet_toast_timer / PET_TOAST_FADE_DURATION, 0.0, 1.0)


func _position_pet_toast() -> void:
	if _pet_toast_label == null or not is_instance_valid(_chameleon_pet):
		return
	var toast_w := _pet_toast_label.size.x
	var x := clampf(_chameleon_pet.global_position.x - toast_w * 0.5, ARENA_RECT.position.x + 8.0, ARENA_RECT.end.x - toast_w - 8.0)
	var y := clampf(_chameleon_pet.global_position.y - 44.0, ARENA_RECT.position.y + 8.0, ARENA_RECT.end.y - 30.0)
	_pet_toast_label.position = Vector2(x, y)


func _on_pet_loot_reached(drop_node: Node2D, _item_id: String) -> void:
	for i in range(_loot_drops.size() - 1, -1, -1):
		if _loot_drops[i].get("node") == drop_node:
			_collect_loot_drop_at(i)
			break
	if is_instance_valid(_chameleon_pet):
		_chameleon_pet.update_loot_targets(_loot_drops)


func _collect_loot_drop_at(index: int) -> void:
	var drop: Dictionary = _loot_drops[index]
	var drop_node: Node2D = drop.get("node") as Node2D
	var item_id := str(drop.get("item_id", loot_item_id))
	var gold_amt := int(drop.get("gold", loot_gold_value)) + thief_passive_gold_bonus
	loot_items += 1
	loot_gold += gold_amt
	loot_collected.emit(item_id, gold_amt)
	if is_instance_valid(drop_node):
		drop_node.queue_free()
	_loot_drops.remove_at(index)
	_refresh_hud("Pet grabbed %s (+%dg)! Loot: %d | Gold: %dg" % [item_id, gold_amt, loot_items, loot_gold])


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
	_chameleon_pet.gremlin_aggro_radius = gremlin_aggro_radius
	_chameleon_pet.gremlin_speed = gremlin_speed
	_chameleon_pet.collect_radius = loot_pickup_radius
	_chameleon_pet.set_follow_target(_feet_anchor, _get_grounded_pet_offset())
	_chameleon_pet.set_follow_bounds(ARENA_RECT, 22.0)
	_chameleon_pet.loot_node_reached.connect(_on_pet_loot_reached)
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
	_hud_label.text = "DUNGEON  |  GOLD: %d  |  LOOT: %d  |  KILLS: %d  |  Q:%s E:%s R:%s  |  LENS: %s" % [
		loot_gold,
		loot_items,
		monsters_defeated,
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

	# Floating chameleon treasure-detection toast
	_pet_toast_label = _make_label("", Vector2.ZERO, Vector2(280.0, 26.0), 13)
	_pet_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pet_toast_label.z_index = HUD_Z_INDEX
	_pet_toast_label.visible = false
	add_child(_pet_toast_label)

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
