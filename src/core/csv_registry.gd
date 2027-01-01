class_name CsvRegistry
extends RefCounted

## Parses and validates project CSV data tables under res://data/.
## Enforces required columns, unique IDs, and valid scope values
## ("jam_30m" | "endless_reuse") per DESIGN.md and manifest.json.

const DEFAULT_DATA_DIR := "res://data"
const VALID_SCOPES := ["jam_30m", "endless_reuse"]

const REQUIRED_COLUMNS := {
	"items": [
		"id",
		"name",
		"category",
		"gear_slot",
		"rarity",
		"base_price",
		"durability_max",
		"enchantable",
		"tags",
		"scope",
	],
	"haggle_rules": [
		"id",
		"archetype",
		"preferred_tags",
		"ignored_tags",
		"base_offer_pct",
		"max_offer_pct",
		"max_patience",
		"patience_loss_per_counter",
		"rarity_mult",
		"scope",
	],
	"deadlines": [
		"id",
		"week",
		"due_day",
		"due_tick",
		"gold_due",
		"scaling_mult",
		"fail_ending_id",
		"notes",
		"scope",
	],
	"skills": [
		"id",
		"unit_id",
		"name",
		"skill_type",
		"unlock_level",
		"mana_cost",
		"cooldown_sec",
		"effect_tags",
		"scope",
	],
	"recipes": [
		"id",
		"output_item_id",
		"output_qty",
		"ingredients",
		"gold_cost",
		"category",
		"unlock_week",
		"scope",
	],
}

const NON_EMPTY_COLUMNS := {
	"items": ["id", "name", "category", "rarity", "base_price", "scope"],
	"haggle_rules": ["id", "archetype", "base_offer_pct", "max_offer_pct", "max_patience", "scope"],
	"deadlines": ["id", "week", "due_day", "due_tick", "gold_due", "scaling_mult", "scope"],
	"skills": ["id", "unit_id", "name", "skill_type", "unlock_level", "scope"],
	"recipes": ["id", "output_item_id", "output_qty", "ingredients", "gold_cost", "category", "scope"],
}

var _tables: Dictionary = {}
var _rows_by_id: Dictionary = {}
var _last_errors: PackedStringArray = PackedStringArray()


func load_all(data_dir: String = DEFAULT_DATA_DIR) -> Dictionary:
	_tables.clear()
	_rows_by_id.clear()
	_last_errors = PackedStringArray()

	var all_ok := true
	var results := {}

	for table_name in REQUIRED_COLUMNS.keys():
		var csv_path := data_dir.path_join("%s.csv" % table_name)
		var res := load_table(table_name, csv_path)
		results[table_name] = res
		if not res.ok:
			all_ok = false
			for err in res.errors:
				_last_errors.append(err)

	return {
		"ok": all_ok,
		"tables": results,
		"errors": _last_errors.duplicate(),
	}


func load_table(
	table_name: String,
	csv_path: String = "",
	required_columns: Array = []
) -> Dictionary:
	var errors := PackedStringArray()
	var resolved_path := csv_path if not csv_path.is_empty() else DEFAULT_DATA_DIR.path_join("%s.csv" % table_name)
	var req_cols: Array = required_columns if not required_columns.is_empty() else REQUIRED_COLUMNS.get(table_name, [])

	if req_cols.is_empty():
		errors.append("[%s] No required column schema defined." % table_name)
		return _make_result(false, table_name, resolved_path, [], errors)

	var file := FileAccess.open(resolved_path, FileAccess.READ)
	if file == null:
		errors.append("[%s] Failed to open CSV '%s' (err=%d)." % [table_name, resolved_path, FileAccess.get_open_error()])
		return _make_result(false, table_name, resolved_path, [], errors)

	var raw_rows: Array = []
	while not file.eof_reached():
		var line := file.get_csv_line()
		if _is_blank_csv_line(line):
			continue
		raw_rows.append(line)
	file.close()

	return _parse_and_validate_rows(table_name, resolved_path, raw_rows, req_cols)


func get_rows(table_name: String, active_scope: String = "", include_jam_in_endless: bool = true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _tables.has(table_name):
		return out

	for row in _tables[table_name]:
		if active_scope.is_empty():
			out.append(row)
		elif active_scope == "endless_reuse" and include_jam_in_endless:
			if row.get("scope", "") in VALID_SCOPES:
				out.append(row)
		elif row.get("scope", "") == active_scope:
			out.append(row)

	return out


func get_by_id(table_name: String, row_id: String) -> Dictionary:
	if not _rows_by_id.has(table_name):
		return {}
	return _rows_by_id[table_name].get(row_id, {})


func has_table(table_name: String) -> bool:
	return _tables.has(table_name)


func get_errors() -> PackedStringArray:
	return _last_errors.duplicate()


func _parse_and_validate_rows(
	table_name: String,
	csv_path: String,
	raw_rows: Array,
	required_columns: Array
) -> Dictionary:
	var errors := PackedStringArray()
	if raw_rows.is_empty():
		errors.append("[%s] CSV '%s' is empty or missing header row." % [table_name, csv_path])
		return _make_result(false, table_name, csv_path, [], errors)

	var header_line: PackedStringArray = raw_rows[0]
	var headers: PackedStringArray = PackedStringArray()
	var seen_headers := {}

	for i in range(header_line.size()):
		var col := header_line[i].strip_edges()
		if i == 0:
			col = col.trim_prefix("\ufeff")
		if col.is_empty():
			errors.append("[%s] Empty column header at index %d." % [table_name, i])
		elif seen_headers.has(col):
			errors.append("[%s] Duplicate column header '%s'." % [table_name, col])
		else:
			seen_headers[col] = i
		headers.append(col)

	for req_col in required_columns:
		if not seen_headers.has(req_col):
			errors.append("[%s] Missing required column '%s'." % [table_name, req_col])

	if not seen_headers.has("scope"):
		errors.append("[%s] Missing mandatory 'scope' column." % table_name)

	if not errors.is_empty():
		return _make_result(false, table_name, csv_path, [], errors)

	var non_empty_cols: Array = NON_EMPTY_COLUMNS.get(table_name, ["id", "scope"])
	var parsed_rows: Array[Dictionary] = []
	var index_by_id := {}

	for row_idx in range(1, raw_rows.size()):
		var values: PackedStringArray = raw_rows[row_idx]
		var csv_line_no := row_idx + 1

		if values.size() != headers.size():
			errors.append("[%s:%d] Expected %d columns, got %d." % [table_name, csv_line_no, headers.size(), values.size()])
			continue

		var record := {}
		for col_idx in range(headers.size()):
			record[headers[col_idx]] = values[col_idx].strip_edges()

		var row_valid := true
		for col_name in non_empty_cols:
			if record.has(col_name) and str(record[col_name]).is_empty():
				errors.append("[%s:%d] Required value for '%s' is empty." % [table_name, csv_line_no, col_name])
				row_valid = false

		var scope_val := str(record.get("scope", ""))
		if not (scope_val in VALID_SCOPES):
			errors.append("[%s:%d] Invalid scope '%s' (expected jam_30m or endless_reuse)." % [table_name, csv_line_no, scope_val])
			row_valid = false

		var row_id := str(record.get("id", ""))
		if not row_id.is_empty():
			if index_by_id.has(row_id):
				errors.append("[%s:%d] Duplicate id '%s'." % [table_name, csv_line_no, row_id])
				row_valid = false
			elif row_valid:
				index_by_id[row_id] = record

		if row_valid:
			parsed_rows.append(record)

	var ok := errors.is_empty()
	if ok:
		_tables[table_name] = parsed_rows
		_rows_by_id[table_name] = index_by_id

	return _make_result(ok, table_name, csv_path, parsed_rows, errors)


func _is_blank_csv_line(line: PackedStringArray) -> bool:
	if line.is_empty():
		return true
	for cell in line:
		if not cell.strip_edges().is_empty():
			return false
	return true


func _make_result(
	ok: bool,
	table_name: String,
	csv_path: String,
	rows: Array,
	errors: PackedStringArray
) -> Dictionary:
	return {
		"ok": ok,
		"table": table_name,
		"path": csv_path,
		"rows": rows,
		"errors": errors,
	}
