## MOD-570 分阶段计时用环形生成器：在 build 的各阶段方法外包一层计时（微秒）后原样调父类；类型分配不是方法，
## 记成「去交叉结束 → 传送开始（或 build 返回）」那一段；build 总时减去各段 = 余项（开头的状态清零与收尾）。
## 有嵌套时只记最外层（深度计数），不重复相加。另记每次尝试 build 结束时的随机状态、失败规则与 validate 耗时。只给对照用，不登记进生成器表。
class_name Mod570Gen
extends RingMapGenerator

const PHASE_OF := {
	"_make_core": "铺点", "_make_ring_nodes": "铺点",
	"_lay_skeleton": "路线骨架与换乘", "_lay_pivots": "路线骨架与换乘",
	"_lay_zones": "高危区", "_link_zone_trees": "高危区", "_isolate_zones": "高危区",
	"_link_candidates": "候选连边",
	"_repair_inward": "补路与去交叉", "_rescue_stranded": "补路与去交叉", "_reconnect_islands": "补路与去交叉",
	"_break_tangentials": "补路与去交叉", "_fix_crossings": "补路与去交叉",
	"_add_portals": "传送",
}
const PHASES := ["铺点", "路线骨架与换乘", "高危区", "候选连边", "补路与去交叉", "类型分配", "传送", "余项"]

var tries: Array = []
var nested := 0
var _depth := 0
var _t := 0
var _fix_end := -1
var _rng_ref: RandomNumberGenerator = null


func _cur() -> Dictionary:
	return tries[-1]


func _enter() -> void:
	_depth += 1
	if _depth == 1:
		_t = Time.get_ticks_usec()
	else:
		nested += 1


func _leave(fn: String) -> void:
	if _depth == 1:
		var ph := String(PHASE_OF[fn])
		var p: Dictionary = _cur()["phases"]
		p[ph] = int(p.get(ph, 0)) + Time.get_ticks_usec() - _t
		_cur()["reached"] = fn
	_depth -= 1


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "phases": {}, "reached": "", "note": "", "built": false, "fails": [], "build_us": 0, "validate_us": 0, "state": 0})
	_fix_end = -1
	_rng_ref = rng
	var t0 := Time.get_ticks_usec()
	var g := super(cfg, rng)
	var t1 := Time.get_ticks_usec()
	var r: Dictionary = _cur()
	if _fix_end >= 0 and not (r["phases"] as Dictionary).has("类型分配"):
		r["phases"]["类型分配"] = t1 - _fix_end     # 类型分配失败：去交叉之后直接返回
	r["build_us"] = t1 - t0
	r["note"] = build_note
	r["built"] = g != null
	r["state"] = rng.state
	var sum := 0
	for k in r["phases"]:
		sum += int(r["phases"][k])
	r["phases"]["余项"] = maxi(0, int(r["build_us"]) - sum)
	return g


func validate(graph: MapGraph, v: MapValidation) -> void:
	var t0 := Time.get_ticks_usec()
	super(graph, v)
	if not tries.is_empty():
		_cur()["validate_us"] = Time.get_ticks_usec() - t0
		_cur()["fails"] = v.failures.duplicate(true)


func _make_core() -> void:
	_enter()
	super()
	_leave("_make_core")


func _make_ring_nodes() -> bool:
	_enter()
	var ok := super()
	_leave("_make_ring_nodes")
	return ok


func _lay_skeleton() -> bool:
	_enter()
	var ok := super()
	_leave("_lay_skeleton")
	return ok


func _lay_pivots() -> void:
	_enter()
	super()
	_leave("_lay_pivots")


func _lay_zones() -> void:
	_enter()
	super()
	_leave("_lay_zones")


func _link_zone_trees() -> void:
	_enter()
	super()
	_leave("_link_zone_trees")


func _link_candidates() -> void:
	_enter()
	super()
	_leave("_link_candidates")


func _isolate_zones() -> void:
	_enter()
	super()
	_leave("_isolate_zones")


func _repair_inward() -> void:
	_enter()
	super()
	_leave("_repair_inward")


func _rescue_stranded() -> void:
	_enter()
	super()
	_leave("_rescue_stranded")


func _reconnect_islands() -> void:
	_enter()
	super()
	_leave("_reconnect_islands")


func _break_tangentials() -> void:
	_enter()
	super()
	_leave("_break_tangentials")


func _fix_crossings() -> void:
	_enter()
	super()
	_leave("_fix_crossings")
	if _depth == 0:
		_fix_end = Time.get_ticks_usec()


func _add_portals() -> void:
	if _fix_end >= 0:
		_cur()["phases"]["类型分配"] = Time.get_ticks_usec() - _fix_end
	_enter()
	super()
	_leave("_add_portals")
