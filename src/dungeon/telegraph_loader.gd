class_name TelegraphLoader
extends RefCounted

## Draft cue-lookup helper stub for procedural combat telegraphs.
## Reads res://data/telegraph_cues.json and wires lookup helpers for the
## 4 jam_30m core bosses (boss_big_slime, boss_wendigo, boss_lord_death,
## boss_cerberus) alongside lock_ratio defaults and shape/severity metadata.

const DEFAULT_CUES_PATH := "res://data/telegraph_cues.json"
const VALID_SCOPES: Array[String] = ["jam_30m", "endless_reuse"]
const JAM_30M_CORE_BOSS_IDS: Array[String] = [
	"boss_big_slime",
	"boss_wendigo",
	"boss_lord_death",
	"boss_cerberus",
]

var _raw_data: Dictionary = {}
var _cues_by_id: Dictionary = {}
var _cues_by_boss: Dictionary = {}
var _lock_ratio_defaults: Dictionary = {}
var _severity_colors: Dictionary = {}
var _shapes: Dictionary = {}
var _boss_skill_cancel_move_sec: float = 3.0
var _loaded: bool = false


func load_cues(path: String = DEFAULT_CUES_PATH) -> Error:
	_clear_cache()
	if not FileAccess.file_exists(path):
		push_error("TelegraphLoader: Missing cues file at %s" % path)
		return ERR_FILE_NOT_FOUND

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("TelegraphLoader: Unable to open %s" % path)
		return FileAccess.get_open_error()

	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_err: Error = json.parse(text)
	if parse_err != OK:
		push_error("TelegraphLoader: JSON parse failed at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return parse_err

	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("TelegraphLoader: Top-level JSON in %s must be an object." % path)
		return ERR_INVALID_DATA

	_raw_data = json.data
	_lock_ratio_defaults = _raw_data.get("lock_ratio_defaults", {}) as Dictionary
	_severity_colors = _raw_data.get("severity_colors", {}) as Dictionary
	_shapes = _raw_data.get("shapes", {}) as Dictionary
	_boss_skill_cancel_move_sec = float(_raw_data.get("boss_skill_cancel_move_sec", 3.0))

	for boss_id in JAM_30M_CORE_BOSS_IDS:
		_cues_by_boss[boss_id] = []

	var raw_cues: Array = _raw_data.get("cues", []) as Array
	for entry in raw_cues:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var cue: Dictionary = entry
		var cue_id := String(cue.get("id", ""))
		var scope := String(cue.get("scope", ""))
		if cue_id.is_empty() or not VALID_SCOPES.has(scope):
			continue
		_cues_by_id[cue_id] = cue

		if String(cue.get("owner_type", "")) == "boss":
			var boss_id := String(cue.get("boss_id", ""))
			if not boss_id.is_empty():
				if not _cues_by_boss.has(boss_id):
					_cues_by_boss[boss_id] = []
				var bucket: Array = _cues_by_boss[boss_id]
				bucket.append(cue)

	_loaded = true
	return OK


func is_loaded() -> bool:
	return _loaded


func get_core_boss_ids() -> Array[String]:
	return JAM_30M_CORE_BOSS_IDS.duplicate()


func is_jam_30m_core_boss(boss_id: String) -> bool:
	return JAM_30M_CORE_BOSS_IDS.has(boss_id)


func get_cue_by_id(cue_id: String) -> Dictionary:
	if not _loaded:
		load_cues()
	if _cues_by_id.has(cue_id):
		return (_cues_by_id[cue_id] as Dictionary).duplicate(true)
	return {}


func get_cues_for_boss(boss_id: String, scope_filter: String = "") -> Array[Dictionary]:
	if not _loaded:
		load_cues()
	var results: Array[Dictionary] = []
	if not _cues_by_boss.has(boss_id):
		return results
	var bucket: Array = _cues_by_boss[boss_id]
	for entry in bucket:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var cue: Dictionary = entry
		if not scope_filter.is_empty() and String(cue.get("scope", "")) != scope_filter:
			continue
		results.append(cue.duplicate(true))
	return results


func get_boss_cue_by_severity(
	boss_id: String,
	severity: String,
	scope_filter: String = "jam_30m"
) -> Dictionary:
	for cue in get_cues_for_boss(boss_id, scope_filter):
		if String(cue.get("severity", "")) == severity:
			return cue
	return {}


func get_core_boss_cue_map(scope_filter: String = "jam_30m") -> Dictionary:
	if not _loaded:
		load_cues()
	var mapped: Dictionary = {}
	for boss_id in JAM_30M_CORE_BOSS_IDS:
		mapped[boss_id] = get_cues_for_boss(boss_id, scope_filter)
	return mapped


func get_lock_ratio(cue: Dictionary) -> float:
	if not _loaded:
		load_cues()
	if cue.has("lock_ratio"):
		return float(cue["lock_ratio"])
	var owner_type := String(cue.get("owner_type", "boss"))
	var severity := String(cue.get("severity", "heavy"))
	var default_key := "%s_%s" % [owner_type, severity]
	if _lock_ratio_defaults.has(default_key):
		return float(_lock_ratio_defaults[default_key])
	var shape := String(cue.get("shape", ""))
	if _shapes.has(shape):
		var shape_def: Dictionary = _shapes[shape]
		var defaults: Dictionary = shape_def.get("defaults", {}) as Dictionary
		if defaults.has("lock_ratio"):
			return float(defaults["lock_ratio"])
	return 0.75


func get_severity_style(severity: String) -> Dictionary:
	if not _loaded:
		load_cues()
	if _severity_colors.has(severity):
		return (_severity_colors[severity] as Dictionary).duplicate(true)
	return {}


func get_shape_schema(shape: String) -> Dictionary:
	if not _loaded:
		load_cues()
	if _shapes.has(shape):
		return (_shapes[shape] as Dictionary).duplicate(true)
	return {}


func get_boss_skill_cancel_move_sec() -> float:
	if not _loaded:
		load_cues()
	return _boss_skill_cancel_move_sec


func validate_core_boss_wiring() -> PackedStringArray:
	if not _loaded:
		load_cues()
	var missing := PackedStringArray()
	for boss_id in JAM_30M_CORE_BOSS_IDS:
		if get_boss_cue_by_severity(boss_id, "heavy", "jam_30m").is_empty():
			missing.append("%s:heavy" % boss_id)
		if get_boss_cue_by_severity(boss_id, "lethal", "jam_30m").is_empty():
			missing.append("%s:lethal" % boss_id)
	return missing


func _clear_cache() -> void:
	_raw_data.clear()
	_cues_by_id.clear()
	_cues_by_boss.clear()
	_lock_ratio_defaults.clear()
	_severity_colors.clear()
	_shapes.clear()
	_boss_skill_cancel_move_sec = 3.0
	_loaded = false
