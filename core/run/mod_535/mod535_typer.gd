## MOD-535：类型分配的记录版。每一步之后拍一张类型与锁定表（步骤名照 assign 的次序），步骤本身原样调用。
class_name Mod535Typer
extends RingTypeAssigner

const STAGES: Array[String] = ["zone", "ends", "exit_shops", "havens", "mix", "weights", "quota", "coverage", "adjacency", "extracts", "materials", "calibrate"]

var snaps: Array = []


func snap(stage: String) -> void:
	var types := {}
	for id in _g.node_ids():
		types[id] = String(_g.get_node(id).type)
	var fx: Array = _fixed.keys()
	fx.sort()
	snaps.append({"stage": stage, "types": types, "fixed": fx})


func _assign_zone_content() -> void:
	snap("start")
	super._assign_zone_content()
	snap("zone")


func _fix_route_ends() -> void:
	super._fix_route_ends()
	snap("ends")


func _place_exit_shops() -> void:
	super._place_exit_shops()
	snap("exit_shops")


func _place_route_havens() -> void:
	super._place_route_havens()
	snap("havens")


func _assign_route_mix() -> void:
	super._assign_route_mix()
	snap("mix")


func _assign_by_weights() -> void:
	super._assign_by_weights()
	snap("weights")


func _enforce_quota() -> void:
	super._enforce_quota()
	snap("quota")


func _enforce_coverage() -> void:
	super._enforce_coverage()
	snap("coverage")


func _enforce_adjacency() -> void:
	super._enforce_adjacency()
	snap("adjacency")


func _place_extracts() -> void:
	super._place_extracts()
	snap("extracts")


func _assign_material_kinds() -> void:
	super._assign_material_kinds()
	snap("materials")


func _calibrate_routes() -> void:
	super._calibrate_routes()
	snap("calibrate")
