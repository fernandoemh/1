extends Node2D

## Minimal self-contained Godot 4 greybox shop loop.
## Controls:
## - Move: Arrow keys or WASD
## - Interact: Space or E (near Stock Crate to pick up 1 block; near Shelf to place 1 block)
## - Haggle: 1/2/3 or Up/Down to pick 100%/115%/130% offer; Space or E to pitch
## - Cycle Item: Q or Tab (when hand is empty)
## - Day End: R (advance to Day + 1 if quota met, or restart Day 1 if quota missed) | D (enter Dungeon)
## - Quick Demo Reset: F9 (resets to Day 1 cleanly from any state)
## - Debug Events Toggle: F8 (off by default; pulls 1 row from data/events.csv per tick)

const DUNGEON_SCENE_PATH := "res://src/greybox/dungeon.tscn"
const VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const ROOM_RECT := Rect2(120.0, 100.0, 912.0, 456.0)

const PLAYER_SPEED := 260.0
const PLAYER_SIZE := Vector2(36.0, 36.0)
const CUSTOMER_SPEED := 170.0
const CUSTOMER_SIZE := 34.0

const INTERACT_RANGE := 95.0
const MAX_SHELF_SLOTS := 4
const TICKS_PER_DAY := 5
const TAG_MATCH_MULTIPLIER := 1.25
const HAGGLE_OFFER_PCTS := [100, 115, 130]
const CUSTOMER_SPAWN_DELAY := 0.75

const CRATE_POS := Vector2(240.0, 328.0)
const SHELF_POS := Vector2(576.0, 328.0)
const DOOR_POS := Vector2(968.0, 328.0)
const CUSTOMER_SHELF_POS := Vector2(672.0, 328.0)

enum CustomerState {
	IDLE_OUTSIDE,
	WALKING_TO_SHELF,
	WAITING_FOR_STOCK,
	HAGGLING,
	LEAVING,
}

var gold: int = 0
var shelf_count: int = 0
var tick: int = 0
var day: int = 1
var carrying_block: bool = false
var day_ended: bool = false
var day_quota_met: bool = false

var items: Dictionary = {}
var deadlines: Dictionary = {}
var characters: Array[Dictionary] = []
var haggle_rules: Dictionary = {}
var events: Array[Dictionary] = []
var active_customer: Dictionary = {}
var cycle_item_ids: Array[String] = []
var active_item_index: int = 0
var active_item_id: String = ""
var active_item_name: String = "Block"
var base_price: int = 10
var day_quota: int = 50

var haggle_active: bool = false
var haggle_offer_index: int = 0
var haggle_patience: int = 3
var haggle_quote: Dictionary = {}

var debug_events_enabled: bool = false
var active_event: Dictionary = {}
var _debug_event_index: int = -1

var customer_state: CustomerState = CustomerState.IDLE_OUTSIDE
var customer_timer: float = 0.5
var customer_carrying: bool = false

var _player_node: Node2D
var _player_carry_block: ColorRect
var _customer_node: Node2D
var _customer_carry_block: ColorRect
var _customer_name_label: Label
var _customer_status_label: Label

var _crate_border: ColorRect
var _crate_label: Label
var _shelf_border: ColorRect
var _shelf_slot_blocks: Array[ColorRect] = []

var _hud_label: Label
var _hint_label: Label
var _haggle_panel: ColorRect
var _haggle_label: Label
var _day_end_panel: ColorRect
var _day_end_label: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	items = CsvRegistry.load_items("res://data/items.csv")
	deadlines = CsvRegistry.load_deadlines("res://data/deadlines.csv")
	characters = CsvRegistry.load_characters("res://data/characters.csv")
	haggle_rules = CsvRegistry.load_haggle_rules("res://data/haggle_rules.csv")
	events = CsvRegistry.load_events("res://data/events.csv")
	_build_cycleable_items()
	_apply_economy_for_day(day)
	_build_scene()
	_refresh_visuals()
	_refresh_hud("Pick up a block at CRATE [Space/E], then place it on SHELF.")


func _process(delta: float) -> void:
	if not day_ended and not haggle_active:
		_update_player(delta)
		_update_interact_highlights()
	_update_customer(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_F9 or key_event.physical_keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		_restart_from_day_one("Demo reset [F9]: Day 1 restored.")
		return

	if key_event.keycode == KEY_F8 or key_event.physical_keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		_toggle_debug_events()
		return

	if day_ended:
		if key_event.keycode == KEY_R or key_event.physical_keycode == KEY_R:
			if day_quota_met:
				_start_next_day()
			else:
				_restart_from_day_one()
		elif key_event.keycode == KEY_D or key_event.physical_keycode == KEY_D:
			get_viewport().set_input_as_handled()
			get_tree().change_scene_to_file(DUNGEON_SCENE_PATH)
		return

	if haggle_active:
		_handle_haggle_input(key_event)
		return

	if key_event.keycode == KEY_Q or key_event.physical_keycode == KEY_Q or key_event.keycode == KEY_TAB or key_event.physical_keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		_cycle_active_item()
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
				_spawn_random_customer()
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
				_begin_haggle()
				customer_state = CustomerState.HAGGLING
			else:
				_customer_status_label.text = "WAIT..."

		CustomerState.HAGGLING:
			if day_ended or shelf_count <= 0:
				_end_haggle()
				customer_state = CustomerState.LEAVING

		CustomerState.LEAVING:
			_customer_node.position = _customer_node.position.move_toward(DOOR_POS, CUSTOMER_SPEED * delta)
			if _customer_node.position.distance_to(DOOR_POS) <= 2.0:
				_customer_node.visible = false
				customer_carrying = false
				_customer_carry_block.visible = false
				customer_timer = CUSTOMER_SPAWN_DELAY
				customer_state = CustomerState.IDLE_OUTSIDE


func _begin_haggle() -> void:
	haggle_active = true
	haggle_offer_index = 0
	haggle_quote = _get_sale_quote()
	var rule := _get_haggle_rule_for_customer(active_customer)
	var event_mods := _get_active_event_modifiers()
	haggle_patience = maxi(1, int(rule.get("max_patience", 3)) + int(event_mods.get("patience_delta", 0)))
	_customer_status_label.text = "HAGGLE"
	_haggle_panel.visible = true
	_refresh_haggle_ui()
	_refresh_hud("Haggle with %s: pick 1/2/3 (or Up/Down) and press Space/E to pitch." % str(active_customer.get("name", "Buyer")))


func _end_haggle() -> void:
	haggle_active = false
	if _haggle_panel != null:
		_haggle_panel.visible = false


func _handle_haggle_input(key_event: InputEventKey) -> void:
	var kc := key_event.keycode
	var pkc := key_event.physical_keycode
	if kc == KEY_1 or kc == KEY_KP_1:
		haggle_offer_index = 0
		_refresh_haggle_ui()
	elif kc == KEY_2 or kc == KEY_KP_2:
		haggle_offer_index = 1
		_refresh_haggle_ui()
	elif kc == KEY_3 or kc == KEY_KP_3:
		haggle_offer_index = 2
		_refresh_haggle_ui()
	elif kc == KEY_UP or pkc == KEY_W:
		haggle_offer_index = posmod(haggle_offer_index - 1, HAGGLE_OFFER_PCTS.size())
		_refresh_haggle_ui()
	elif kc == KEY_DOWN or pkc == KEY_S:
		haggle_offer_index = posmod(haggle_offer_index + 1, HAGGLE_OFFER_PCTS.size())
		_refresh_haggle_ui()
	elif kc == KEY_SPACE or kc == KEY_E or pkc == KEY_E:
		_submit_haggle_pitch()


func _submit_haggle_pitch() -> void:
	var offer_pct: int = int(HAGGLE_OFFER_PCTS[haggle_offer_index])
	var eval := _evaluate_haggle_pitch(offer_pct, haggle_quote)
	var buyer_name := str(active_customer.get("name", "Buyer"))

	if bool(eval["accepted"]):
		var paid: int = int(eval["final_price"])
		_end_haggle()
		_customer_status_label.text = "+%dg" % paid
		_complete_customer_purchase(paid, offer_pct, haggle_quote)
		customer_state = CustomerState.LEAVING
	else:
		var loss: int = int(eval["patience_loss"])
		haggle_patience -= loss
		if haggle_patience <= 0:
			_end_haggle()
			_customer_status_label.text = "WALKOUT"
			_refresh_hud("%s rejected %d%% and walked out! Next buyer arriving." % [buyer_name, offer_pct])
			customer_state = CustomerState.LEAVING
		else:
			_refresh_haggle_ui("Rejected %d%%! Try lower." % offer_pct)
			_refresh_hud("%s rejected %d%% pitch (patience left: %d). Pick a lower offer." % [buyer_name, offer_pct, haggle_patience])


func _refresh_haggle_ui(feedback: String = "") -> void:
	if _haggle_label == null:
		return
	var buyer_name := str(active_customer.get("name", "Buyer"))
	var buyer_arch := str(active_customer.get("archetype", "Customer"))
	var match_str := "TAG MATCH (+25%)" if bool(haggle_quote.get("matched", false)) else "NO TAG MATCH"
	var options_parts: PackedStringArray = PackedStringArray()
	for i in range(HAGGLE_OFFER_PCTS.size()):
		var pct: int = int(HAGGLE_OFFER_PCTS[i])
		var preview := _compute_pitched_price(pct, haggle_quote)
		var marker := ">" if i == haggle_offer_index else " "
		options_parts.append("%s[%d] %d%% (%dg)" % [marker, i + 1, pct, preview])
	var footer_line := "%s  |  1-3 / Up-Down: Select  |  Space/E: Pitch" % feedback if not feedback.is_empty() else "1-3 / Up-Down: Select  |  Space/E: Pitch"
	_haggle_label.text = "HAGGLE: %s (%s)  |  %s  |  Patience: %d\n%s\n%s" % [
		buyer_name,
		buyer_arch,
		match_str,
		haggle_patience,
		"   ".join(options_parts),
		footer_line,
	]


func _complete_customer_purchase(paid: int, offer_pct: int, quote: Dictionary) -> void:
	var matched: bool = bool(quote.get("matched", false))
	var matched_tag: String = str(quote.get("matched_tag", ""))
	var buyer_name: String = str(active_customer.get("name", "Buyer"))
	var match_note := "(preferred '%s' %.2fx)" % [matched_tag, TAG_MATCH_MULTIPLIER] if matched else "(no tag match)"

	shelf_count -= 1
	gold += paid
	tick += 1
	if debug_events_enabled:
		_advance_debug_event_on_tick()
	customer_carrying = true
	_customer_carry_block.visible = true

	if tick >= TICKS_PER_DAY:
		day_ended = true
		day_quota_met = gold >= day_quota
		_day_end_panel.visible = true
		var quota_status := "QUOTA MET" if day_quota_met else "QUOTA MISSED"
		var next_prompt := "[R] Start Day %d  |  [D] Dungeon" % (day + 1) if day_quota_met else "[R] Restart Day 1  |  [D] Dungeon"
		_day_end_label.text = "DAY %d COMPLETE (%d/%d TICKS)\nGold: %d  |  Quota: %d (%s)\nShelf: %d/%d\n%s" % [
			day,
			tick,
			TICKS_PER_DAY,
			gold,
			day_quota,
			quota_status,
			shelf_count,
			MAX_SHELF_SLOTS,
			next_prompt,
		]
		_refresh_visuals()
		_refresh_hud("%s accepted %d%% (+%dg %s). Day %d ended (%s)! %s." % [buyer_name, offer_pct, paid, match_note, day, quota_status, next_prompt])
	else:
		_refresh_visuals()
		_refresh_hud("%s accepted %d%% for %s (+%dg %s). Tick %d/%d." % [buyer_name, offer_pct, active_item_name, paid, match_note, tick, TICKS_PER_DAY])


func _spawn_random_customer() -> void:
	var pool: Array[Dictionary] = []
	for entry in characters:
		if str(entry.get("scope", "jam_30m")).strip_edges() == "jam_30m":
			pool.append(entry)
	if pool.is_empty():
		pool = characters

	if not pool.is_empty():
		active_customer = pool[randi() % pool.size()]
	else:
		active_customer = {
			"id": "char_default",
			"name": "Buyer",
			"archetype": "Customer",
			"species": "unknown",
			"sex_or_gender": "unspecified",
			"pronouns": "they/them",
			"identity_note": "",
			"preferred_tags": "",
			"haggle_tolerance": 1.0,
		}

	if _customer_name_label != null:
		var char_mods := _get_character_trait_modifiers(active_customer)
		_customer_name_label.text = "%s%s\n%s" % [
			str(active_customer.get("name", "Buyer")),
			str(char_mods.get("label_suffix", "")),
			str(active_customer.get("archetype", "Customer")),
		]


func _get_haggle_rule_for_customer(customer: Dictionary) -> Dictionary:
	var arch_key := str(customer.get("archetype", "default")).strip_edges().to_lower().replace(" ", "_")
	if haggle_rules.has(arch_key):
		return haggle_rules[arch_key]
	if haggle_rules.has("default"):
		return haggle_rules["default"]
	return {
		"base_offer_pct": 100,
		"max_offer_pct": 115,
		"max_patience": 3,
		"patience_loss_per_counter": 1,
		"rarity_mult": 1.0,
	}


## Extension point: plug in species, sex_or_gender, pronouns, identity_note, or extra animal traits here.
func _get_character_trait_modifiers(_customer: Dictionary) -> Dictionary:
	return {
		"price_mult": 1.0,
		"tolerance_bonus": 0.0,
		"label_suffix": "",
	}


## Extension point: plug in active random event modifiers from data/events.csv here.
func _get_active_event_modifiers() -> Dictionary:
	if not debug_events_enabled or active_event.is_empty():
		return {
			"event_id": "",
			"name": "",
			"price_mult": 1.0,
			"patience_delta": 0,
		}
	return {
		"event_id": str(active_event.get("id", "")),
		"name": str(active_event.get("name", "")),
		"price_mult": float(active_event.get("price_mult", 1.0)),
		"patience_delta": int(active_event.get("patience_delta", 0)),
	}


func _toggle_debug_events() -> void:
	debug_events_enabled = not debug_events_enabled
	if not debug_events_enabled:
		active_event = {}
		_debug_event_index = -1
		if haggle_active:
			_refresh_haggle_ui()
		_refresh_hud("Debug Events [F8]: OFF (neutral defaults restored).")
	else:
		_refresh_hud("Debug Events [F8]: ON (pulls 1 data/events.csv row per tick).")


func _advance_debug_event_on_tick() -> void:
	var pool: Array[Dictionary] = []
	for entry in events:
		if str(entry.get("scope", "jam_30m")).strip_edges() == "jam_30m":
			pool.append(entry)
	if pool.is_empty():
		pool = events
	if pool.is_empty():
		active_event = {}
		return
	_debug_event_index = (_debug_event_index + 1) % pool.size()
	active_event = pool[_debug_event_index]


func _compute_pitched_price(offer_pct: int, quote: Dictionary) -> int:
	var char_mods := _get_character_trait_modifiers(active_customer)
	var event_mods := _get_active_event_modifiers()
	var total_mult := (float(offer_pct) / 100.0) * float(char_mods.get("price_mult", 1.0)) * float(event_mods.get("price_mult", 1.0))
	return maxi(1, int(round(float(quote.get("price", base_price)) * total_mult)))


func _evaluate_haggle_pitch(offer_pct: int, quote: Dictionary) -> Dictionary:
	var rule := _get_haggle_rule_for_customer(active_customer)
	var char_mods := _get_character_trait_modifiers(active_customer)
	var rule_max := float(rule.get("max_offer_pct", 115))
	var tolerance := float(active_customer.get("haggle_tolerance", 1.0)) + float(char_mods.get("tolerance_bonus", 0.0))
	var tag_bonus := 15.0 if bool(quote.get("matched", false)) else 0.0
	var max_accept_pct := maxi(100, int(round(rule_max + (tolerance - 1.0) * 25.0 + tag_bonus)))
	return {
		"accepted": offer_pct <= max_accept_pct,
		"max_accept_pct": max_accept_pct,
		"final_price": _compute_pitched_price(offer_pct, quote),
		"patience_loss": maxi(1, int(rule.get("patience_loss_per_counter", 1))),
	}


func _get_sale_quote() -> Dictionary:
	var item_tags_raw := str(items.get(active_item_id, {}).get("tags", ""))
	var pref_tags_raw := str(active_customer.get("preferred_tags", ""))

	var pref_set := {}
	for tag in pref_tags_raw.split(";", false):
		var cleaned := tag.strip_edges().to_lower()
		if not cleaned.is_empty():
			pref_set[cleaned] = true

	var matched := false
	var matched_tag := ""
	for tag in item_tags_raw.split(";", false):
		var cleaned := tag.strip_edges().to_lower()
		if pref_set.has(cleaned):
			matched = true
			matched_tag = cleaned
			break

	var final_price := int(round(float(base_price) * (TAG_MATCH_MULTIPLIER if matched else 1.0)))
	return {
		"price": final_price,
		"matched": matched,
		"matched_tag": matched_tag,
	}


func _start_next_day() -> void:
	day += 1
	_apply_economy_for_day(day)
	tick = 0
	day_ended = false
	day_quota_met = false
	_end_haggle()
	_day_end_panel.visible = false
	_customer_node.visible = false
	customer_carrying = false
	_customer_carry_block.visible = false
	customer_state = CustomerState.IDLE_OUTSIDE
	customer_timer = CUSTOMER_SPAWN_DELAY
	_refresh_visuals()
	_refresh_hud("Day %d started! Restock the SHELF from the CRATE." % day)


func _restart_from_day_one(reason_text: String = "Restarted Day 1! Gold, tick, and shelf reset.") -> void:
	day = 1
	gold = 0
	tick = 0
	shelf_count = 0
	carrying_block = false
	day_ended = false
	day_quota_met = false
	_end_haggle()
	active_event = {}
	_debug_event_index = -1
	active_item_index = 0
	_apply_economy_for_day(day)
	if _player_node != null:
		_player_node.position = Vector2(400.0, 328.0)
	_day_end_panel.visible = false
	_customer_node.visible = false
	customer_carrying = false
	_customer_carry_block.visible = false
	customer_state = CustomerState.IDLE_OUTSIDE
	customer_timer = CUSTOMER_SPAWN_DELAY
	_refresh_visuals()
	_refresh_hud(reason_text)


func _build_cycleable_items() -> void:
	cycle_item_ids.clear()
	for item_id in items.keys():
		var entry: Dictionary = items[item_id]
		if str(entry.get("scope", "jam_30m")).strip_edges() != "jam_30m":
			continue
		var tags_raw := str(entry.get("tags", ""))
		var has_no_sell := false
		for tag in tags_raw.split(";", false):
			if tag.strip_edges() == "no_sell":
				has_no_sell = true
				break
		if has_no_sell:
			continue
		if int(entry.get("base_price", 0)) > 0:
			cycle_item_ids.append(str(item_id))


func _cycle_active_item() -> void:
	if carrying_block:
		_refresh_hud("Place your carried block before cycling items [Q/Tab].")
		return
	if cycle_item_ids.size() <= 1:
		_refresh_hud("No other jam_30m items to cycle.")
		return
	active_item_index = (active_item_index + 1) % cycle_item_ids.size()
	_apply_active_item()
	_refresh_visuals()
	_refresh_hud("Selected %s (%dg)." % [active_item_name, base_price])


func _apply_active_item() -> void:
	if not cycle_item_ids.is_empty():
		active_item_index = posmod(active_item_index, cycle_item_ids.size())
		active_item_id = cycle_item_ids[active_item_index]
		var entry: Dictionary = items[active_item_id]
		active_item_name = str(entry.get("name", active_item_id))
		base_price = int(entry.get("base_price", 10))
	else:
		active_item_id = "default_block"
		active_item_name = "Block"
		base_price = 10


func _apply_economy_for_day(target_day: int) -> void:
	_apply_active_item()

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
	if _crate_label != null:
		_crate_label.text = "CRATE\n%s (%dg)" % [active_item_name, base_price]


func _refresh_hud(hint_text: String) -> void:
	var evt_suffix := ""
	if debug_events_enabled:
		if active_event.is_empty():
			evt_suffix = "  |  EVT[F8]: NEXT TICK"
		else:
			var evt_mods := _get_active_event_modifiers()
			evt_suffix = "  |  EVT[F8]: %s (%.2fx, pat %+d)" % [
				str(evt_mods.get("name", "")),
				float(evt_mods.get("price_mult", 1.0)),
				int(evt_mods.get("patience_delta", 0)),
			]
	_hud_label.text = "DAY %d  |  GOLD: %d/%d  |  %s  |  PRICE: %dg  |  SHELF: %d/%d  |  TICK: %d/%d%s" % [
		day,
		gold,
		day_quota,
		active_item_name,
		base_price,
		shelf_count,
		MAX_SHELF_SLOTS,
		tick,
		TICKS_PER_DAY,
		evt_suffix,
	]
	var carry_state := active_item_name if carrying_block else "empty"
	_hint_label.text = "%s  [Hand: %s | Space/E: Interact | Q/Tab: Cycle | F9: Reset]" % [hint_text, carry_state]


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
	_crate_border = _make_box_station(CRATE_POS, Vector2(72.0, 72.0), "")
	_crate_label = _make_label("CRATE", Vector2(CRATE_POS.x - 110.0, CRATE_POS.y + 44.0), Vector2(220.0, 44.0), 14)
	_crate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_crate_label)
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

	var door_label := _make_label("DOOR", Vector2(ROOM_RECT.end.x - 78.0, DOOR_POS.y + 48.0), Vector2(68.0, 24.0), 14)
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

	_customer_name_label = _make_label("", Vector2(-90.0, -half_c - 58.0), Vector2(180.0, 34.0), 12)
	_customer_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_customer_node.add_child(_customer_name_label)

	_customer_status_label = _make_label("BUYER", Vector2(-42.0, half_c + 4.0), Vector2(84.0, 20.0), 13)
	_customer_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_customer_node.add_child(_customer_status_label)

	# Top HUD Label
	_hud_label = _make_label("", Vector2(24.0, 26.0), Vector2(1104.0, 48.0), 18)
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hud_label)

	# Bottom Hint Label
	_hint_label = _make_label("", Vector2(24.0, 566.0), Vector2(1104.0, 56.0), 14)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint_label)

	# Haggle Pitch Panel
	_haggle_panel = ColorRect.new()
	_haggle_panel.color = Color.WHITE
	_haggle_panel.position = Vector2(196.0, 108.0)
	_haggle_panel.size = Vector2(760.0, 118.0)
	_haggle_panel.z_index = 15
	_haggle_panel.visible = false
	add_child(_haggle_panel)

	var haggle_inner := ColorRect.new()
	haggle_inner.color = Color.BLACK
	haggle_inner.position = Vector2(2.0, 2.0)
	haggle_inner.size = Vector2(756.0, 114.0)
	_haggle_panel.add_child(haggle_inner)

	_haggle_label = _make_label("", Vector2(14.0, 8.0), Vector2(728.0, 98.0), 14)
	_haggle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_haggle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_haggle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	haggle_inner.add_child(_haggle_label)

	# Day-End Prompt Overlay (positioned above SHELF to avoid overlap)
	_day_end_panel = ColorRect.new()
	_day_end_panel.color = Color.WHITE
	_day_end_panel.position = Vector2(316.0, 108.0)
	_day_end_panel.size = Vector2(520.0, 148.0)
	_day_end_panel.z_index = 20
	_day_end_panel.visible = false
	add_child(_day_end_panel)

	var day_end_inner := ColorRect.new()
	day_end_inner.color = Color.BLACK
	day_end_inner.position = Vector2(3.0, 3.0)
	day_end_inner.size = Vector2(514.0, 142.0)
	_day_end_panel.add_child(day_end_inner)

	_day_end_label = _make_label("", Vector2(16.0, 10.0), Vector2(482.0, 122.0), 18)
	_day_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_day_end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
