## MOD-533：类型分配的记录版。路线校准这一步前后拍类型表；校准期间每次求总违规量都记下分值与当时的路线分、构成（深拷贝），
## 每次改型都记下节点、旧类型、新类型与此前求过几次分。步骤本身原样调用。
class_name Mod533Typer
extends RingTypeAssigner

var in_cal := false
var cal_ran := false
var before_types: Dictionary = {}
var before_fixed: Array = []
var after_types: Dictionary = {}
var evals: Array = []
var puts: Array = []


func _calibrate_routes() -> void:
	before_types = _types_now()
	before_fixed = _fixed.keys()
	before_fixed.sort()
	cal_ran = true
	in_cal = true
	super._calibrate_routes()
	in_cal = false
	after_types = _types_now()


func _violation_of(sums: Array, comps: Array) -> float:
	var v := super._violation_of(sums, comps)
	if in_cal:
		evals.append({"v": v, "sums": sums.duplicate(true), "comps": comps.duplicate(true)})
	return v


func _put_type(id: int, type: StringName, fix: bool) -> void:
	if in_cal:
		puts.append({"id": id, "old": String(_g.get_node(id).type), "new": String(type), "at": evals.size()})
	super._put_type(id, type, fix)


func _types_now() -> Dictionary:
	var out := {}
	for id in _g.node_ids():
		out[id] = String(_g.get_node(id).type)
	return out
