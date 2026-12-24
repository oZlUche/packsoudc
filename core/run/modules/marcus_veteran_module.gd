class_name MarcusVeteranModule
extends RunModule

const ID := &"marcus_veteran"
const _MARCUS_ID := &"marcus"
const _REGULAR_PCT := 2
const _ELITE_PCT := 3
const _CORE_PCT := 5

var _grades: Dictionary = {}


static func of(run: RunState) -> MarcusVeteranModule:
	if run == null:
		return null
	return run.module(ID) as MarcusVeteranModule


func id() -> StringName:
	return ID


func total_pct() -> int:
	var total := 0
	for raw in _grades.values():
		total += int(raw)
	return total


func install(run: RunState) -> void:
	if run == null:
		return
	if _run != null and _run != run:
		_disconnect_events(_run)
	_run = run
	if run.events == null or not is_instance_valid(run.events):
		return
	if not run.events.battle_finished.is_connected(_on_battle_finished):
		run.events.battle_finished.connect(_on_battle_finished)


func dispose() -> void:
	if _run != null:
		_disconnect_events(_run)
	super()


func to_dict() -> Dictionary:
	var grades := {}
	for raw_key in _grades.keys():
		grades[String(raw_key)] = int(_grades[raw_key])
	return {"grades": grades}


func restore(d: Dictionary) -> void:
	_grades.clear()
	if d.is_empty() or not d.has("grades"):
		return
	var raw_grades: Variant = d["grades"]
	if not (raw_grades is Dictionary):
		return
	var grades: Dictionary = raw_grades
	for raw_key in grades.keys():
		var enemy_id := _valid_identity(raw_key)
		if enemy_id.is_empty() or _grades.has(enemy_id):
			continue
		var grade := _parse_grade(grades[raw_key])
		if grade > 0:
			_grades[enemy_id] = grade


func _disconnect_events(run: RunState) -> void:
	if run == null or run.events == null:
		return
	if not is_instance_valid(run.events):
		return
	if run.events.battle_finished.is_connected(_on_battle_finished):
		run.events.battle_finished.disconnect(_on_battle_finished)


func _on_battle_finished(_node: MapNode, result: BattleResult, won: bool) -> void:
	if paused or _run == null or _run.events == null:
		return
	if not is_instance_valid(_run.events):
		return
	if not won or result == null or result.winner != 0:
		return
	if _run.character_id != _MARCUS_ID:
		return

	var raw_last: Variant = _run.events.get("last_battle")
	if not (raw_last is Dictionary):
		return
	var last: Dictionary = raw_last
	if last.is_empty():
		return

	if last.has("smite") and last["smite"] != false:
		return

	var raw_content: Variant = last.get("content")
	if not (raw_content is Dictionary):
		return
	var content: Dictionary = raw_content
	var enemy_id := _enemy_identity(content)
	if enemy_id.is_empty() or _grades.has(enemy_id):
		return

	var kind: Variant = last.get("type", &"battle")
	_grades[enemy_id] = _grade_for(kind)


func _grade_for(raw_type: Variant) -> int:
	var value_type := typeof(raw_type)
	if value_type != TYPE_STRING and value_type != TYPE_STRING_NAME:
		return _REGULAR_PCT
	match String(raw_type):
		"elite":
			return _ELITE_PCT
		"core":
			return _CORE_PCT
		_:
			return _REGULAR_PCT


func _enemy_identity(content: Dictionary) -> String:
	return _valid_identity(content.get("enemy"))


func _valid_identity(raw: Variant) -> String:
	var value_type := typeof(raw)
	if value_type != TYPE_STRING and value_type != TYPE_STRING_NAME:
		return ""
	var value := String(raw)
	if value.is_empty() or value.strip_edges() != value:
		return ""
	return value


func _parse_grade(raw: Variant) -> int:
	match typeof(raw):
		TYPE_INT:
			var value := int(raw)
			if value == _REGULAR_PCT or value == _ELITE_PCT or value == _CORE_PCT:
				return value
		TYPE_FLOAT:
			var value := float(raw)
			if value == 2.0:
				return _REGULAR_PCT
			if value == 3.0:
				return _ELITE_PCT
			if value == 5.0:
				return _CORE_PCT
	return -1
