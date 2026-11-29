class_name TuningStore
extends RefCounted
## Live-editable gameplay tuning, grouped in [TuningCategory]s.
##
## Edits write straight into the registered tuning resources (the same
## instances the guards and lights use) and call [method Resource.emit_changed],
## so the game reacts immediately. Values can be saved to user://, reset to the
## .tres defaults, and exported/imported as CSV:
## [codeblock]
## category,target,property,value
## Detection,guard,detection_time,0.6
## Lighting,lighting,dim_levels,1|0.75|0.5|0.25
## [/codeblock]
## Import also accepts ";" as the separator with "0,6" decimals (French Excel).

const SAVE_PATH := "user://tuning.cfg"
const CSV_HEADER := "category,target,property,value"
const LIST_SEPARATOR := "|"

var categories: Array[TuningCategory] = []

var _targets: Dictionary[String, Resource] = {}
var _defaults: Dictionary[String, Variant] = {}


## [param targets] maps target keys (see [member TuningParam.target]) to the
## live resources. Their current values become the reset defaults.
func _init(targets: Dictionary[String, Resource], cats: Array[TuningCategory]) -> void:
	_targets = targets
	categories = cats
	for p: TuningParam in all_params():
		var r := _targets.get(p.target) as Resource
		if r != null:
			var v: Variant = r.get(p.property)
			_defaults[_key(p.target, p.property)] = v.duplicate() if v is PackedFloat32Array else v


## Every parameter across all categories.
func all_params() -> Array[TuningParam]:
	var out: Array[TuningParam] = []
	for c: TuningCategory in categories:
		out.append_array(c.params)
	return out


## The parameter for [param target]/[param property], or null.
func find_param(target: String, property: String) -> TuningParam:
	for p: TuningParam in all_params():
		if p.target == target and String(p.property) == property:
			return p
	return null


## Category title that owns [param param].
func category_of(param: TuningParam) -> String:
	for c: TuningCategory in categories:
		if c.params.has(param):
			return c.title
	return ""


## Current scalar value (a bool reads as 1.0 / 0.0).
func get_value(p: TuningParam) -> float:
	var r := _targets.get(p.target) as Resource
	if r == null:
		return 0.0
	var v: Variant = r.get(p.property)
	if v is bool:
		return 1.0 if v else 0.0
	return float(v)


## Sets a scalar value (clamped, snapped, int-preserving) and notifies listeners.
func set_value(p: TuningParam, value: float) -> void:
	var r := _targets.get(p.target) as Resource
	if r == null:
		return
	value = clamp_to_param(p, value)
	if typeof(r.get(p.property)) == TYPE_BOOL:
		r.set(p.property, value >= 0.5)
	elif typeof(r.get(p.property)) == TYPE_INT:
		r.set(p.property, roundi(value))
	else:
		r.set(p.property, value)
	r.emit_changed()


## Current list value (copy).
func get_list(p: TuningParam) -> PackedFloat32Array:
	var r := _targets.get(p.target) as Resource
	return (r.get(p.property) as PackedFloat32Array).duplicate() if r != null else PackedFloat32Array()


## Replaces a list value (each entry clamped; never fewer than min_items).
func set_list(p: TuningParam, values: PackedFloat32Array) -> void:
	var r := _targets.get(p.target) as Resource
	if r == null or values.size() < p.min_items:
		return
	var clean := PackedFloat32Array()
	for v: float in values:
		clean.append(clamp_to_param(p, v))
	r.set(p.property, clean)
	r.emit_changed()


## Changes one list entry.
func set_list_item(p: TuningParam, index: int, value: float) -> void:
	var list := get_list(p)
	if index >= 0 and index < list.size():
		list[index] = value
		set_list(p, list)


## Appends [param value] and re-sorts the list from brightest to dimmest.
func add_list_item(p: TuningParam, value: float) -> void:
	var list := get_list(p)
	list.append(value)
	set_list(p, sorted_descending(list))


## Removes entry [param index] (refused if it would go below min_items).
func remove_list_item(p: TuningParam, index: int) -> void:
	var list := get_list(p)
	if list.size() > p.min_items and index >= 0 and index < list.size():
		list.remove_at(index)
		set_list(p, list)


## Restores the .tres defaults for one category, or all when null.
func reset_to_defaults(category: TuningCategory = null) -> void:
	for p: TuningParam in (category.params if category != null else all_params()):
		var d: Variant = _defaults.get(_key(p.target, p.property))
		if d == null:
			continue
		if p.is_list:
			set_list(p, d as PackedFloat32Array)
		else:
			set_value(p, 1.0 if d is bool and d else float(d))


## Saves every value to a ConfigFile.
func save(path: String = SAVE_PATH) -> Error:
	var cfg := ConfigFile.new()
	for p: TuningParam in all_params():
		cfg.set_value(p.target, String(p.property), get_list(p) if p.is_list else get_value(p))
	return cfg.save(path)


## Loads values saved by [method save]. Unknown keys are ignored.
func load_saved(path: String = SAVE_PATH) -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return err
	for p: TuningParam in all_params():
		if not cfg.has_section_key(p.target, String(p.property)):
			continue
		var v: Variant = cfg.get_value(p.target, String(p.property))
		if p.is_list and v is PackedFloat32Array:
			set_list(p, v)
		elif not p.is_list and (v is float or v is int or v is bool):
			set_value(p, float(v))
	return OK


## Writes every value as CSV to [param path].
func export_csv(path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(to_csv())
	f.close()
	return OK


## Reads a CSV file and applies it. Returns {"applied": int, "skipped": int, "error": Error}.
func import_csv(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"applied": 0, "skipped": 0, "error": FileAccess.get_open_error()}
	var result := apply_csv(f.get_as_text())
	f.close()
	result["error"] = OK
	return result


## Every value as CSV text (header + one row per parameter).
func to_csv() -> String:
	var lines := PackedStringArray([CSV_HEADER])
	for p: TuningParam in all_params():
		var value := ""
		if p.is_list:
			var parts := PackedStringArray()
			for v: float in get_list(p):
				parts.append(_num(v))
			value = LIST_SEPARATOR.join(parts)
		else:
			value = _num(get_value(p))
		lines.append("%s,%s,%s,%s" % [category_of(p), p.target, p.property, value])
	return "\n".join(lines) + "\n"


## Applies CSV text. Rows for unknown parameters or with bad values are skipped.
## Returns {"applied": int, "skipped": int}.
func apply_csv(text: String) -> Dictionary:
	var applied := 0
	var skipped := 0
	for row: PackedStringArray in parse_csv(text):
		var p := find_param(row[1], row[2])
		if p == null:
			skipped += 1
			continue
		if p.is_list:
			var values := PackedFloat32Array()
			var ok := true
			for part: String in row[3].split(LIST_SEPARATOR, false):
				if not part.strip_edges().is_valid_float():
					ok = false
				values.append(part.strip_edges().to_float())
			if not ok or values.size() < p.min_items:
				skipped += 1
				continue
			set_list(p, sorted_descending(values))
		else:
			var cell := row[3].strip_edges().to_lower()
			if cell == "true" or cell == "on":
				cell = "1"
			elif cell == "false" or cell == "off":
				cell = "0"
			if not cell.is_valid_float():
				skipped += 1
				continue
			set_value(p, cell.to_float())
		applied += 1
	return {"applied": applied, "skipped": skipped}


## Parses CSV text into rows of [category, target, property, value].
## Skips blank lines, "#" comments and the header. Accepts "," or ";"
## separators; with ";" a decimal comma ("0,6") is converted to a point.
static func parse_csv(text: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for raw: String in text.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var semicolon := line.contains(";")
		var cells := line.split(";" if semicolon else ",")
		if cells.size() < 4:
			continue
		var row := PackedStringArray()
		for i: int in 4:
			row.append(cells[i].strip_edges().trim_prefix("\"").trim_suffix("\""))
		if row[0].to_lower() == "category":
			continue
		if semicolon:
			row[3] = row[3].replace(",", ".")
		rows.append(row)
	return rows


## Clamps to the param's range and snaps to its step.
static func clamp_to_param(p: TuningParam, value: float) -> float:
	value = clampf(value, p.min_value, p.max_value)
	if p.step > 0.0:
		value = clampf(snappedf(value, p.step), p.min_value, p.max_value)
	return value


## Copy of [param values] sorted from highest to lowest.
static func sorted_descending(values: PackedFloat32Array) -> PackedFloat32Array:
	var arr := Array(values)
	arr.sort()
	arr.reverse()
	return PackedFloat32Array(arr)


static func _num(v: float) -> String:
	return String.num(v, 4)


static func _key(target: String, property: StringName) -> String:
	return "%s/%s" % [target, property]
