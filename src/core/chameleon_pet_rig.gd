class_name ChameleonPetRig
extends Node2D

## Thin swappable Chameleon Lens Pet rig (role: loot_pickup_pet, scope: jam_30m).
## Accepts external mask_texture, lens_material, follow_target, and optional audio
## overrides while supplying safe placeholder defaults so future art/audio/actor
## swaps require zero core refactoring.

signal loot_picked_up(item_id: String)
signal loot_node_reached(loot_node: Node2D, item_id: String)

const DEFAULT_MASK_PATH := "res://assets/vfx/chameleon_lens_mask.png"
const DEFAULT_SHADER_PATH := "res://src/vfx/chameleon_lens.gdshader"

@export var mask_texture: Texture2D:
	set(value):
		mask_texture = value
		_apply_mask_texture()

@export var lens_material: ShaderMaterial:
	set(value):
		lens_material = value
		_apply_lens_material()

@export var follow_target: Node2D
@export var follow_offset: Vector2 = Vector2(-24.0, 10.0)
@export var follow_speed: float = 8.0
@export var follow_bounds: Rect2 = Rect2()
@export var bounds_margin: float = 20.0
@export_range(32.0, 420.0, 4.0) var gremlin_aggro_radius: float = 220.0
@export_range(60.0, 600.0, 10.0) var gremlin_speed: float = 310.0
@export_range(8.0, 48.0, 2.0) var collect_radius: float = 22.0
@export var sprite_scale: Vector2 = Vector2.ONE:
	set(value):
		sprite_scale = value
		if _lens_sprite != null:
			_lens_sprite.scale = sprite_scale

@export var force_fallback: bool = false:
	set(value):
		force_fallback = value
		_sync_shader_params()

@export_range(0.0, 0.08, 0.001) var distortion_strength: float = 0.018:
	set(value):
		distortion_strength = value
		_sync_shader_params()

@export_range(0.01, 0.5, 0.01) var edge_feather: float = 0.18:
	set(value):
		edge_feather = value
		_sync_shader_params()

@export var rim_tint: Color = Color(0.75, 0.96, 0.85, 0.45):
	set(value):
		rim_tint = value
		_sync_shader_params()

var _back_buffer: BackBufferCopy
var _lens_sprite: Sprite2D
var _pickup_audio: AudioStreamPlayer2D
var _loot_target: Node2D
var _loot_target_item_id: String = ""


func _ready() -> void:
	_ensure_nodes()
	_apply_mask_texture()
	_apply_lens_material()
	_sync_shader_params()
	if is_instance_valid(follow_target):
		global_position = _clamp_to_bounds(follow_target.global_position + follow_offset)


func _process(delta: float) -> void:
	if is_instance_valid(_loot_target):
		var target_pos := _clamp_to_bounds(_loot_target.global_position)
		global_position = _clamp_to_bounds(global_position.move_toward(target_pos, maxf(1.0, gremlin_speed) * delta))
		if global_position.distance_to(_loot_target.global_position) <= collect_radius:
			var reached_node := _loot_target
			var reached_id := _loot_target_item_id
			_loot_target = null
			_loot_target_item_id = ""
			trigger_loot_pickup(reached_id)
			loot_node_reached.emit(reached_node, reached_id)
		return

	_loot_target = null
	_loot_target_item_id = ""
	if not is_instance_valid(follow_target):
		return
	var desired := _clamp_to_bounds(follow_target.global_position + follow_offset)
	var weight := 1.0 - exp(-maxf(0.0, follow_speed) * delta)
	global_position = _clamp_to_bounds(global_position.lerp(desired, weight))


func set_mask_texture(tex: Texture2D) -> void:
	mask_texture = tex


func set_lens_material(mat: ShaderMaterial) -> void:
	lens_material = mat


func set_follow_target(target: Node2D, offset: Variant = null) -> void:
	follow_target = target
	if offset is Vector2:
		follow_offset = offset


func set_follow_bounds(bounds: Rect2, margin: float = 20.0) -> void:
	follow_bounds = bounds
	bounds_margin = maxf(0.0, margin)
	if is_inside_tree():
		global_position = _clamp_to_bounds(global_position)


func set_fallback_mode(enabled: bool) -> void:
	force_fallback = enabled


func set_loot_pickup_audio(player: AudioStreamPlayer2D) -> void:
	_pickup_audio = player


func trigger_loot_pickup(item_id: String = "") -> void:
	if is_instance_valid(_pickup_audio):
		_pickup_audio.play()
	loot_picked_up.emit(item_id)


func set_loot_target(target_node: Node2D, item_id: String = "") -> void:
	_loot_target = target_node
	_loot_target_item_id = item_id


func clear_loot_target() -> void:
	_loot_target = null
	_loot_target_item_id = ""


func is_chasing_loot() -> bool:
	return is_instance_valid(_loot_target)


## Selects the nearest eligible loot drop within gremlin_aggro_radius (checked against
## pet or follow_target). Clears the target when none remain so the pet returns to leash.
func update_loot_targets(drops: Array) -> void:
	var anchor_pos := follow_target.global_position if is_instance_valid(follow_target) else global_position
	var best_node: Node2D = null
	var best_id := ""
	var best_dist := INF

	for entry in drops:
		var node: Node2D = null
		var item_id := ""
		if entry is Dictionary:
			node = entry.get("node") as Node2D
			item_id = str(entry.get("item_id", ""))
		elif entry is Node2D:
			node = entry as Node2D
		if not is_instance_valid(node):
			continue

		var pos := node.global_position
		var dist_pet := pos.distance_to(global_position)
		var dist_anchor := pos.distance_to(anchor_pos)
		if dist_pet <= gremlin_aggro_radius or dist_anchor <= gremlin_aggro_radius:
			if dist_pet < best_dist:
				best_dist = dist_pet
				best_node = node
				best_id = item_id

	_loot_target = best_node
	_loot_target_item_id = best_id


func get_lens_sprite() -> Sprite2D:
	_ensure_nodes()
	return _lens_sprite


func is_using_fallback() -> bool:
	return force_fallback or OS.has_feature("web")


func _clamp_to_bounds(pos: Vector2) -> Vector2:
	if not follow_bounds.has_area():
		return pos
	var min_x := follow_bounds.position.x + bounds_margin
	var max_x := follow_bounds.end.x - bounds_margin
	var min_y := follow_bounds.position.y + bounds_margin
	var max_y := follow_bounds.end.y - bounds_margin
	if min_x > max_x:
		min_x = follow_bounds.get_center().x
		max_x = min_x
	if min_y > max_y:
		min_y = follow_bounds.get_center().y
		max_y = min_y
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))


func _ensure_nodes() -> void:
	if _back_buffer == null:
		_back_buffer = BackBufferCopy.new()
		_back_buffer.name = "LensBackBuffer"
		_back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		add_child(_back_buffer)

	if _lens_sprite == null:
		_lens_sprite = Sprite2D.new()
		_lens_sprite.name = "LensSprite"
		_lens_sprite.scale = sprite_scale
		add_child(_lens_sprite)


func _apply_mask_texture() -> void:
	if _lens_sprite == null:
		return
	if mask_texture != null:
		_lens_sprite.texture = mask_texture
	elif ResourceLoader.exists(DEFAULT_MASK_PATH):
		_lens_sprite.texture = load(DEFAULT_MASK_PATH) as Texture2D
	else:
		_lens_sprite.texture = _create_placeholder_mask_texture()


func _apply_lens_material() -> void:
	if _lens_sprite == null:
		return
	if lens_material != null:
		_lens_sprite.material = lens_material
	elif ResourceLoader.exists(DEFAULT_SHADER_PATH):
		var mat := ShaderMaterial.new()
		mat.shader = load(DEFAULT_SHADER_PATH) as Shader
		_lens_sprite.material = mat
	else:
		_lens_sprite.material = null
	_sync_shader_params()


func _sync_shader_params() -> void:
	var fallback := is_using_fallback()
	if _back_buffer != null:
		_back_buffer.visible = not fallback

	if _lens_sprite == null or not (_lens_sprite.material is ShaderMaterial):
		return
	var mat := _lens_sprite.material as ShaderMaterial
	mat.set_shader_parameter("distortion_strength", distortion_strength)
	mat.set_shader_parameter("edge_feather", edge_feather)
	mat.set_shader_parameter("rim_tint", rim_tint)
	mat.set_shader_parameter("use_fallback", fallback)


func _create_placeholder_mask_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 48
	tex.height = 48
	return tex
