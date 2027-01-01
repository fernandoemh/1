extends Node2D

## Minimal self-contained Godot 4 greybox shop loop.
## Controls:
## - Move: Arrow keys or WASD
## - Interact: Space or E (near Stock Crate to pick up 1 block; near Shelf to place 1 block)
## - Next Day: R (when day ends at 5 ticks)

const VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const ROOM_RECT := Rect2(120.0, 100.0, 912.0, 456.0)

const PLAYER_SPEED := 260.0
const PLAYER_SIZE := Vector2(36.0, 36.0)
const CUSTOMER_SPEED := 170.0
const CUSTOMER_SIZE := 34.0

const INTERACT_RANGE := 95.0
const MAX_SHELF_SLOTS := 4
const TICKS_PER_DAY := 5
const CUSTOMER_SPAWN_DELAY := 0.75
const CUSTOMER_BUY_PAUSE := 0.25

const CRATE_POS := Vector2(240.0, 328.0)
const SHELF_POS := Vector2(576.0, 328.0)
const DOOR_POS := Vector2(968.0, 328.0)
const CUSTOMER_SHELF_POS := Vector2(672.0, 328.0)

enum CustomerState {
	IDLE_OUTSIDE,
	WALKING_TO_SHELF,
	WAITING_FOR_STOCK,
	BUYING_PAUSE,
	LEAVING,
}

var gold: int = 0
var shelf_count: int = 0
var tick: int = 0
var day: int = 1
var carrying_block: bool = false
var day_ended: bool = false

var items: Dictionary = {}
var deadlines: Dictionary = {}
var active_item_id: String = ""
var base_price: int = 10
var day_quota: int = 50

var customer_state: CustomerState = CustomerState.IDLE_OUTSIDE
var customer_timer: float = 0.5
var customer_carrying: bool = false

var _player_node: Node2D
var _player_carry_block: ColorRect
var _customer_node: Node2D
var _customer_carry_block: ColorRect
var _customer_status_label: Label

var _crate_border: ColorRect
var _shelf_border: ColorRect
var _shelf_slot_blocks: Array[ColorRect] = []

var _hud_label: Label
var _hint_label: Label
var _day_end_panel: ColorRect
var _day_end_label: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	items = CsvRegistry.load_items("res://data/items.csv")
	deadlines = CsvRegistry.load_deadlines("res://data/deadlines.csv")
	_apply_economy_for_day(day)
	_build_scene()
	_refresh_visuals()
	_refresh_hud("Pick up a block at CRATE [Space/E], then place it on SHELF.")


func _process(delta: float) -> void:
	if not day_ended:
		_update_player(delta)
		_update_interact_highlights()
	_update_customer(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if day_ended:
		if key_event.keycode == KEY_R or key_event.physical_keycode == KEY_R:
			_start_next_day()
		return

	if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_E or key_event.physical_keycode == KEY_E:
		_try_interact()


func _update_player(delta: float) -> void:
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
		var next_pos := _player_node.position + dir * PLAYER_SPEED * delta
		var half := PLAYER_SIZE * 0.5
		next_pos.x = clampf(next_pos.x, ROOM_RECT.position.x + half.x + 6.0, ROOM_RECT.end.x - half.x - 6.0)
		next_pos.y = clampf(next_pos.y, ROOM_RECT.position.y + half.y + 6.0, ROOM_RECT.end.y - half.y - 6.0)
		_player_node.position = next_pos


func _try_interact() -> void:
	var player_pos := _player_node.position
	var dist_crate := player_pos.distance_to(CRATE_POS)
	var dist_shelf := player_pos.distance_to(SHELF_POS)

	if dist_crate <= INTERACT_RANGE and dist_crate <= dist_shelf:
		if carrying_block:
			_refresh_hud("Already carrying 1 block. Bring it to the SHELF.")
		else:
			carrying_block = true
			_refresh_visuals()
			_refresh_hud("Picked up 1 block. Move to SHELF and press Space/E.")
		return

	if dist_shelf <= INTERACT_RANGE:
		if not carrying_block:
			_refresh_hud("Not carrying a block. Grab one from the CRATE first.")
		elif shelf_count >= MAX_SHELF_SLOTS:
			_refresh_hud("Shelf is full (%d/%d)." % [shelf_count, MAX_SHELF_SLOTS])
		else:
			carrying_block = false
			shelf_count += 1
			_refresh_visuals()
			_refresh_hud("Placed 1 block on SHELF (%d/%d)." % [shelf_count, MAX_SHELF_SLOTS])
		return

	_refresh_hud("Move closer to CRATE or SHELF, then press Space/E.")


func _update_interact_highlights() -> void:
	var player_pos := _player_node.position
	var near_crate := player_pos.distance_to(CRATE_POS) <= INTERACT_RANGE
	var near_shelf := player_pos.distance_to(SHELF_POS) <= INTERACT_RANGE

	_crate_border.color = Color.WHITE if near_crate else Color(0.45, 0.45, 0.45)
	_shelf_border.color = Color.WHITE if near_shelf else Color(0.45, 0.45, 0.45)


func _update_customer(delta: float) -> void:
	match customer_state:
		CustomerState.IDLE_OUTSIDE:
			if day_ended:
				return
			customer_timer -= delta
			if customer_timer <= 0.0:
				_customer_node.position = DOOR_POS
				_customer_node.visible = true
				customer_carrying = false
				_customer_carry_block.visible = false
				_customer_status_label.text = "BUYER"
				customer_state = CustomerState.WALKING_TO_SHELF

		CustomerState.WALKING_TO_SHELF:
			_customer_node.position = _customer_node.position.move_toward(CUSTOMER_SHELF_POS, CUSTOMER_SPEED * delta)
			if _customer_node.position.distance_to(CUSTOMER_SHELF_POS) <= 2.0:
				_customer_node.position = CUSTOMER_SHELF_POS
				customer_state = CustomerState.WAITING_FOR_STOCK

		CustomerState.WAITING_FOR_STOCK:
			if day_ended:
				customer_state = CustomerState.LEAVING
				return
			if shelf_count > 0:
				customer_timer = CUSTOMER_BUY_PAUSE
				_customer_status_label.text = "+%dg" % base_price
				customer_state = CustomerState.BUYING_PAUSE
			else:
				_customer_status_label.text = "WAIT..."

		CustomerState.BUYING_PAUSE:
			customer_timer -= delta
			if customer_timer <= 0.0:
				if shelf_count > 0:
					_complete_customer_purchase()
					customer_state = CustomerState.LEAVING
				else:
					customer_state = CustomerState.WAITING_FOR_STOCK

		CustomerState.LEAVING:
			_customer_node.position = _customer_node.position.move_toward(DOOR_POS, CUSTOMER_SPEED * delta)
			if _customer_node.position.distance_to(DOOR_POS) <= 2.0:
				_customer_node.visible = false
				customer_carrying = false
				_customer_carry_block.visible = false
				customer_timer = CUSTOMER_SPAWN_DELAY
				customer_state = CustomerState.IDLE_OUTSIDE


func _complete_customer_purchase() -> void:
	shelf_count -= 1
	gold += base_price
	tick += 1
	customer_carrying = true
	_customer_carry_block.visible = true

	if tick >= TICKS_PER_DAY:
		day_ended = true
		_day_end_panel.visible = true
		var quota_status := "QUOTA MET" if gold >= day_quota else "BELOW QUOTA"
		_day_end_label.text = "DAY %d COMPLETE (%d/%d TICKS)\nGold: %d  |  Quota: %d (%s)\nShelf: %d/%d\nPress [R] to start Day %d" % [
			day,
			tick,
			TICKS_PER_DAY,
			gold,
			day_quota,
			quota_status,
			shelf_count,
			MAX_SHELF_SLOTS,
			day + 1,
		]
		_refresh_visuals()
		_refresh_hud("Day %d ended! Press [R] to begin Day %d." % [day, day + 1])
	else:
		_refresh_visuals()
		_refresh_hud("Customer bought 1 block (+%d gold). Tick %d/%d." % [base_price, tick, TICKS_PER_DAY])


func _start_next_day() -> void:
	day += 1
	_apply_economy_for_day(day)
	tick = 0
	day_ended = false
	_day_end_panel.visible = false
	_customer_node.visible = false
	customer_carrying = false
	_customer_carry_block.visible = false
	customer_state = CustomerState.IDLE_OUTSIDE
	customer_timer = CUSTOMER_SPAWN_DELAY
	_refresh_visuals()
	_refresh_hud("Day %d started! Restock the SHELF from the CRATE." % day)


func _apply_economy_for_day(target_day: int) -> void:
	var sellable_ids: Array[String] = []
	for item_id in items.keys():
		var entry: Dictionary = items[item_id]
		if int(entry.get("base_price", 0)) > 0:
			sellable_ids.append(str(item_id))

	if not sellable_ids.is_empty():
		active_item_id = sellable_ids[(target_day - 1) % sellable_ids.size()]
		base_price = int(items[active_item_id].get("base_price", 10))
	else:
		active_item_id = "default_block"
		base_price = 10

	if deadlines.has(target_day):
		day_quota = int(deadlines[target_day])
	elif not deadlines.is_empty():
		var days_sorted: Array = deadlines.keys()
		days_sorted.sort()
		day_quota = int(deadlines[days_sorted[-1]])
		for d in days_sorted:
			if int(d) >= target_day:
				day_quota = int(deadlines[d])
				break
	else:
		day_quota = 50


func _refresh_visuals() -> void:
	_player_carry_block.visible = carrying_block
	for i in range(_shelf_slot_blocks.size()):
		_shelf_slot_blocks[i].visible = i < shelf_count


func _refresh_hud(hint_text: String) -> void:
	_hud_label.text = "DAY %d  |  GOLD: %d/%d  |  PRICE: %dg  |  SHELF: %d/%d  |  TICK: %d/%d" % [
		day,
		gold,
		day_quota,
		base_price,
		shelf_count,
		MAX_SHELF_SLOTS,
		tick,
		TICKS_PER_DAY,
	]
	var carry_state := "1 block" if carrying_block else "empty"
	_hint_label.text = "%s   [Hand: %s | Move: WASD/Arrows | Interact: Space/E]" % [hint_text, carry_state]


func _build_scene() -> void:
	# Pure black void background
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.position = Vector2.ZERO
	bg.size = VIEWPORT_SIZE
	add_child(bg)

	# White playfield frame
	var room_border := ColorRect.new()
	room_border.color = Color(0.28, 0.28, 0.28)
	room_border.position = ROOM_RECT.position - Vector2(2.0, 2.0)
	room_border.size = ROOM_RECT.size + Vector2(4.0, 4.0)
	add_child(room_border)

	var room_fill := ColorRect.new()
	room_fill.color = Color.BLACK
	room_fill.position = ROOM_RECT.position
	room_fill.size = ROOM_RECT.size
	add_child(room_fill)

	# Stock Crate (left)
	_crate_border = _make_box_station(CRATE_POS, Vector2(72.0, 72.0), "CRATE")
	var crate_stock := ColorRect.new()
	crate_stock.color = Color(0.85, 0.85, 0.85)
	crate_stock.position = CRATE_POS - Vector2(14.0, 14.0)
	crate_stock.size = Vector2(28.0, 28.0)
	add_child(crate_stock)

	# 4-Slot Shelf (center)
	_shelf_border = _make_box_station(SHELF_POS, Vector2(104.0, 104.0), "SHELF")
	var slot_offsets := [
		Vector2(-24.0, -24.0),
		Vector2(24.0, -24.0),
		Vector2(-24.0, 24.0),
		Vector2(24.0, 24.0),
	]
	for offset in slot_offsets:
		var slot_frame := ColorRect.new()
		slot_frame.color = Color(0.22, 0.22, 0.22)
		slot_frame.position = SHELF_POS + offset - Vector2(16.0, 16.0)
		slot_frame.size = Vector2(32.0, 32.0)
		add_child(slot_frame)

		var slot_block := ColorRect.new()
		slot_block.color = Color.WHITE
		slot_block.position = SHELF_POS + offset - Vector2(11.0, 11.0)
		slot_block.size = Vector2(22.0, 22.0)
		slot_block.visible = false
		add_child(slot_block)
		_shelf_slot_blocks.append(slot_block)

	# Door marker (right)
	var door_strip := ColorRect.new()
	door_strip.color = Color(0.55, 0.55, 0.55)
	door_strip.position = Vector2(ROOM_RECT.end.x - 4.0, DOOR_POS.y - 42.0)
	door_strip.size = Vector2(8.0, 84.0)
	add_child(door_strip)

	var door_label := _make_label("DOOR", Vector2(ROOM_RECT.end.x - 56.0, DOOR_POS.y + 48.0), Vector2(60.0, 24.0), 14)
	door_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(door_label)

	# Player square (ColorRect)
	_player_node = Node2D.new()
	_player_node.position = Vector2(400.0, 328.0)
	add_child(_player_node)

	var player_body := ColorRect.new()
	player_body.color = Color.WHITE
	player_body.position = -PLAYER_SIZE * 0.5
	player_body.size = PLAYER_SIZE
	_player_node.add_child(player_body)

	var player_core := ColorRect.new()
	player_core.color = Color.BLACK
	player_core.position = Vector2(-6.0, -6.0)
	player_core.size = Vector2(12.0, 12.0)
	_player_node.add_child(player_core)

	_player_carry_block = ColorRect.new()
	_player_carry_block.color = Color.WHITE
	_player_carry_block.position = Vector2(-8.0, -PLAYER_SIZE.y * 0.5 - 20.0)
	_player_carry_block.size = Vector2(16.0, 16.0)
	_player_carry_block.visible = false
	_player_node.add_child(_player_carry_block)

	var player_tag := _make_label("YOU", Vector2(-28.0, PLAYER_SIZE.y * 0.5 + 4.0), Vector2(56.0, 20.0), 13)
	player_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player_node.add_child(player_tag)

	# Customer square (Polygon2D)
	_customer_node = Node2D.new()
	_customer_node.position = DOOR_POS
	_customer_node.visible = false
	add_child(_customer_node)

	var half_c := CUSTOMER_SIZE * 0.5
	var customer_poly := Polygon2D.new()
	customer_poly.color = Color(0.82, 0.82, 0.82)
	customer_poly.polygon = PackedVector2Array([
		Vector2(-half_c, -half_c),
		Vector2(half_c, -half_c),
		Vector2(half_c, half_c),
		Vector2(-half_c, half_c),
	])
	_customer_node.add_child(customer_poly)

	var customer_inner := Polygon2D.new()
	customer_inner.color = Color.BLACK
	customer_inner.polygon = PackedVector2Array([
		Vector2(-8.0, -8.0),
		Vector2(8.0, -8.0),
		Vector2(8.0, 8.0),
		Vector2(-8.0, 8.0),
	])
	_customer_node.add_child(customer_inner)

	_customer_carry_block = ColorRect.new()
	_customer_carry_block.color = Color.WHITE
	_customer_carry_block.position = Vector2(-8.0, -half_c - 20.0)
	_customer_carry_block.size = Vector2(16.0, 16.0)
	_customer_carry_block.visible = false
	_customer_node.add_child(_customer_carry_block)

	_customer_status_label = _make_label("BUYER", Vector2(-42.0, half_c + 4.0), Vector2(84.0, 20.0), 13)
	_customer_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_customer_node.add_child(_customer_status_label)

	# Top HUD Label
	_hud_label = _make_label("", Vector2(120.0, 36.0), Vector2(912.0, 40.0), 22)
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hud_label)

	# Bottom Hint Label
	_hint_label = _make_label("", Vector2(120.0, 574.0), Vector2(912.0, 36.0), 16)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint_label)

	# Day-End Prompt Overlay
	_day_end_panel = ColorRect.new()
	_day_end_panel.color = Color.WHITE
	_day_end_panel.position = Vector2(336.0, 224.0)
	_day_end_panel.size = Vector2(480.0, 180.0)
	_day_end_panel.visible = false
	add_child(_day_end_panel)

	var day_end_inner := ColorRect.new()
	day_end_inner.color = Color.BLACK
	day_end_inner.position = Vector2(3.0, 3.0)
	day_end_inner.size = Vector2(474.0, 174.0)
	_day_end_panel.add_child(day_end_inner)

	_day_end_label = _make_label("", Vector2(16.0, 16.0), Vector2(442.0, 142.0), 20)
	_day_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_end_inner.add_child(_day_end_label)


func _make_box_station(center: Vector2, box_size: Vector2, title: String) -> ColorRect:
	var border := ColorRect.new()
	border.color = Color(0.45, 0.45, 0.45)
	border.position = center - box_size * 0.5 - Vector2(3.0, 3.0)
	border.size = box_size + Vector2(6.0, 6.0)
	add_child(border)

	var inner := ColorRect.new()
	inner.color = Color.BLACK
	inner.position = center - box_size * 0.5
	inner.size = box_size
	add_child(inner)

	var lbl := _make_label(title, Vector2(center.x - 50.0, center.y + box_size.y * 0.5 + 8.0), Vector2(100.0, 24.0), 15)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(lbl)
	return border


func _make_label(text_value: String, pos: Vector2, rect_size: Vector2, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.position = pos
	lbl.size = rect_size
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", font_size)
	return lbl
