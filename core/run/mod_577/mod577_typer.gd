## MOD-577 类型分配的离线副本：子类只在每一步前后各记一次（类型、固定点、本步耗时、喘气处的新增与移除），原样调父类。
## 只在离线副本上跑（Mod577Gen 把拓扑齐了的图与随机状态复制一份交给它），原生成不经过这里。
class_name Mod577Typer
extends RingTypeAssigner

## 步骤名，与 assign 里的调用次序一致；「start」= 道路确定后、类型分配之前
const STEPS := ["start", "zone", "route_ends", "exit_shops", "route_havens", "route_mix", "weights", "quota", "coverage", "adjacency", "extracts", "materials", "calibrate"]
## 卡上点名的四个阶段 → 步骤
const NAMED := {"start": "道路确定后", "route_havens": "固定占位后", "coverage": "覆盖补位后", "calibrate": "路线校准后"}

## 每一步之后：{step, types: {id: type}, fixed: {id: true}, us, made: {t: [ids]}, gone: {t: [ids]}}
var snaps: Array = []
var _t0 := 0


func _snap(step: String) -> void:
	var us := Time.get_ticks_usec() - _t0
	var types := {}
	for id in _g.node_ids():
		types[id] = String(_g.get_node(id).type)
	var made := {}
	var gone := {}
	if not snaps.is_empty():
		var before: Dictionary = snaps[-1]["types"]
		for t in _haven:
			for id in types:
				if types[id] == t and before.get(id, "") != t:
					(made.get_or_add(t, []) as Array).append(id)
				elif before.get(id, "") == t and types[id] != t:
					(gone.get_or_add(t, []) as Array).append(id)
	var snap := {"step": step, "types": types, "fixed": _fixed.duplicate(), "us": us, "made": made, "gone": gone}
	if step == "quota":
		# 覆盖补位前：这一刻能改成 t 的点（原 _can_become 现问，不改状态）。补位过程中这些条件只会更严
		var can := {}
		for t in _haven:
			var ids: Array = []
			for id in _g.node_ids():
				if String(types[id]) != t and _can_become(id, StringName(t)):
					ids.append(id)
			can[t] = ids
		snap["can"] = can
	if snaps.is_empty():
		var absorbed := {}
		for id in _g.node_ids():
			if _absorbed(id):
				absorbed[id] = true
		snap["absorbed"] = absorbed
	snaps.append(snap)
	_t0 = Time.get_ticks_usec()


func _assign_zone_content() -> void:
	_t0 = Time.get_ticks_usec()
	_snap("start")
	super()
	_snap("zone")


func _fix_route_ends() -> void:
	super()
	_snap("route_ends")


func _place_exit_shops() -> void:
	super()
	_snap("exit_shops")


func _place_route_havens() -> void:
	super()
	_snap("route_havens")


func _assign_route_mix() -> void:
	super()
	_snap("route_mix")


func _assign_by_weights() -> void:
	super()
	_snap("weights")


func _enforce_quota() -> void:
	super()
	_snap("quota")


func _enforce_coverage() -> void:
	super()
	_snap("coverage")


func _enforce_adjacency() -> void:
	super()
	_snap("adjacency")


func _place_extracts() -> void:
	super()
	_snap("extracts")


func _assign_material_kinds() -> void:
	super()
	_snap("materials")


func _calibrate_routes() -> void:
	super()
	_snap("calibrate")
