## MOD-547：类型分配的记录版。记下开头的类型，以及每一次改型（第几步、哪个点、旧类型、新类型、是否钉死）；
## 改型前若宿主为这个点与旧类型问过 _share_allows_leaving，连同它的答复一起记下。步骤本身原样调用。
class_name Mod547Typer
extends RingTypeAssigner

var stage := "spawn"
var start_types := {}
var events: Array = []
var asked := {}


func assign(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator) -> bool:
	for id in g.node_ids():
		start_types[id] = String(g.get_node(id).type)
	return super.assign(g, cfg, rng)


func _share_allows_leaving(id: int, old: String) -> bool:
	var ok := super._share_allows_leaving(id, old)
	asked["%d|%s" % [id, old]] = ok
	return ok


func _put_type(id: int, type: StringName, fix: bool) -> void:
	var old := String(_g.get_node(id).type)
	var key := "%d|%s" % [id, old]
	var row := {"stage": stage, "id": id, "old": old, "new": String(type), "fix": fix,
		"asked": asked.has(key), "host_ok": asked.get(key, null)}
	asked = {}
	super._put_type(id, type, fix)
	events.append(row)


func _go(name: String) -> void:
	stage = name
	asked = {}


func _assign_zone_content() -> void:
	_go("zone")
	super._assign_zone_content()


func _fix_route_ends() -> void:
	_go("ends")
	super._fix_route_ends()


func _place_exit_shops() -> void:
	_go("exit_shops")
	super._place_exit_shops()


func _place_route_havens() -> void:
	_go("havens")
	super._place_route_havens()


func _assign_route_mix() -> void:
	_go("mix")
	super._assign_route_mix()


func _assign_by_weights() -> void:
	_go("weights")
	super._assign_by_weights()


func _enforce_quota() -> void:
	_go("quota")
	super._enforce_quota()


func _enforce_coverage() -> void:
	_go("coverage")
	super._enforce_coverage()


func _enforce_adjacency() -> void:
	_go("adjacency")
	super._enforce_adjacency()


func _place_extracts() -> void:
	_go("extracts")
	super._place_extracts()


func _assign_material_kinds() -> void:
	_go("materials")
	super._assign_material_kinds()


func _calibrate_routes() -> void:
	_go("calibrate")
	super._calibrate_routes()
