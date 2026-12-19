## MOD-575 采样版环形生成器：只在 _link_candidates 执行期间，给同环找邻点之外的几块各包一层（调父类原样做）：
## 向内候选（_nearest_inward → _reachable_in_ring，含长度上限与排序）、交叉判断（_crossers）、四岔判断（_can_quad）、
## 连边判断（_link 自身：已有边、改道、借道）、实际加边（_join）。用栈记互斥时间：各块减去子块，_link_candidates 自身剩下的
## 记「环循环与同环弧」（环上找下一个、查已有边、连弧、抽向内条数）。
## [detail] 打开时多做一遍计数（不计时用）：每次 _crossers 实际做几何判断前要过的边（同类、同一对环）、长度上限与槽位偏移的调用次数。
## 同一次 build 里内容相同的查询（同一对点、同一忽略集合、同一边数）记重复（也只在 [detail] 时记）。只给对照用，不登记进生成器表，不改图、不改候选顺序。
class_name Mod575Gen
extends RingMapGenerator

const BLOCKS := ["环循环与同环弧", "向内候选", "交叉判断", "四岔判断", "连边判断", "实际加边"]
const OUTCOMES := ["已有边或同环", "直连", "四岔", "借道", "多处阻挡放弃", "改道失败"]

var detail := false
var tries: Array = []
var _in := false
var _stack: Array = []
var _link_ctx: Array = []
var _seen_cross := {}
var _seen_reach := {}


func _cur() -> Dictionary:
	return tries[-1]


static func _blank_ring() -> Dictionary:
	var o := {"nodes": 0, "want": 0, "got": 0, "scan_slots": 0, "links": 0, "arcs": 0, "radials": 0,
		"cross_calls": 0, "cross_main": 0, "cross_quad": 0, "cross_reroute": 0, "edges_scanned": 0, "edges_kind": 0, "edges_rings": 0, "hits": 0,
		"repeat_cross": 0, "repeat_reach": 0, "limit_calls": 0, "offset_calls": 0, "joins": 0, "idx_rebuild": 0, "idx_edges": 0}
	for k in OUTCOMES:
		o["o:" + k] = 0
	return o


func _ring_row(r: int) -> Dictionary:
	var rings: Dictionary = _cur()["rings"]
	if not rings.has(r):
		rings[r] = _blank_ring()
	return rings[r]


func _push(block: String) -> void:
	_stack.append([block, Time.get_ticks_usec(), 0])


func _pop() -> void:
	var e: Array = _stack.pop_back()
	var dur := Time.get_ticks_usec() - int(e[1])
	var t: Dictionary = _cur()["time"]
	t[e[0]] = int(t.get(e[0], 0)) + dur - int(e[2])
	if not _stack.is_empty():
		_stack[-1][2] = int(_stack[-1][2]) + dur


func _ring_of(id: int) -> int:
	return int(_graph.get_node(id).layout.get("ring", 0))


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	tries.append({"seed": rng.seed, "time": {}, "lc_us": 0, "build_us": 0, "rings": {}, "built": false, "note": "", "state": 0, "fails": [],
		"edges_after": "", "reached_lc": false})
	_seen_cross = {}
	_seen_reach = {}
	var t0 := Time.get_ticks_usec()
	var g := super(cfg, rng)
	var r: Dictionary = _cur()
	r["build_us"] = Time.get_ticks_usec() - t0
	r["built"] = g != null
	r["note"] = build_note
	r["state"] = rng.state
	r["edges_final"] = edge_order(g)
	return g


static func edge_order(g: MapGraph) -> String:
	if g == null:
		return ""
	return ",".join(g.edges.map(func(e: MapEdge) -> String: return "%d-%d" % [e.from_id, e.to_id]))


func validate(graph: MapGraph, v: MapValidation) -> void:
	super(graph, v)
	if not tries.is_empty():
		_cur()["fails"] = v.failures.duplicate(true)


func _link_candidates() -> void:
	var before := _graph.edges.size()
	_in = true
	_cur()["reached_lc"] = true
	var t0 := Time.get_ticks_usec()
	_push("环循环与同环弧")
	super()
	_pop()
	_cur()["lc_us"] = Time.get_ticks_usec() - t0
	_in = false
	# 同环弧与向内边按外端所在环数；边序记下来对齐用
	for i in range(before, _graph.edges.size()):
		var e: MapEdge = _graph.edges[i]
		var ra := _ring_of(e.from_id)
		var rb := _ring_of(e.to_id)
		var row := _ring_row(maxi(ra, rb))
		row["arcs" if ra == rb else "radials"] = int(row["arcs" if ra == rb else "radials"]) + 1
	_cur()["edges_after"] = edge_order(_graph)


## 查已有边（MapGraph.edge_between → edges_of）在加过边之后会整张重建邻接索引（扫全部边）。宿主不能挂，只在紧挨着它的两处
## 看索引是否失效：同环弧那一步的 _ring_next 之后、_link 开头。失效就记一次重建和当时的边数（detail）
func _note_index(r: int) -> void:
	if _in and detail and not bool(_graph.get("_index_valid")):
		var row := _ring_row(r)
		row["idx_rebuild"] = int(row["idx_rebuild"]) + 1
		row["idx_edges"] = int(row["idx_edges"]) + _graph.edges.size()


func _ring_next(r: int, slot: int, dir: int) -> int:
	var out := super(r, slot, dir)
	if _in and detail and _stack.size() == 1:
		_note_index(r)
	return out


func _nearest_inward(from_id: int, to_ring: int, want: int) -> Array[int]:
	if not _in:
		return super(from_id, to_ring, want)
	_push("向内候选")
	var out := super(from_id, to_ring, want)
	_pop()
	var row := _ring_row(_ring_of(from_id))
	row["nodes"] = int(row["nodes"]) + 1
	row["want"] = int(row["want"]) + want
	row["got"] = int(row["got"]) + out.size()
	if to_ring >= 1:
		row["scan_slots"] = int(row["scan_slots"]) + (_ring_slots[to_ring] as Dictionary).size()
	return out


func _reachable_in_ring(from_id: int, to_ring: int) -> Array[int]:
	if _in and detail:
		var key := "%d>%d" % [from_id, to_ring]
		if _seen_reach.has(key):
			var row := _ring_row(_ring_of(from_id))
			row["repeat_reach"] = int(row["repeat_reach"]) + 1
		_seen_reach[key] = true
	return super(from_id, to_ring)


func _within_limit(a: int, b: int) -> bool:
	if _in and detail:
		var row := _ring_row(maxi(_ring_of(a), _ring_of(b)))
		row["limit_calls"] = int(row["limit_calls"]) + 1
	return super(a, b)


func _slot_offset(a: int, b: int) -> float:
	if _in and detail:
		var row := _ring_row(maxi(_ring_of(a), _ring_of(b)))
		row["offset_calls"] = int(row["offset_calls"]) + 1
	return super(a, b)


func _link(p: int, t: int, protect: bool, may_reroute: bool = true) -> Array[int]:
	if not _in:
		return super(p, t, protect, may_reroute)
	if detail:
		_note_index(_ring_of(p))
	_link_ctx.append({"main": -1, "quad": false, "after_quad": false})
	_push("连边判断")
	var out := super(p, t, protect, may_reroute)
	_pop()
	var c: Dictionary = _link_ctx.pop_back()
	var row := _ring_row(_ring_of(p))
	row["links"] = int(row["links"]) + 1
	var k := ""
	if out.size() == 2:
		k = "借道"
	elif out.size() == 1:
		k = "已有边或同环" if int(c["main"]) < 0 else ("直连" if int(c["main"]) == 0 else "四岔")
	else:
		k = "多处阻挡放弃" if int(c["main"]) > 1 else "改道失败"
	row["o:" + k] = int(row["o:" + k]) + 1
	return out


func _can_quad(p: int, t: int, q: int, u: int) -> bool:
	if not _in:
		return super(p, t, q, u)
	if not _link_ctx.is_empty():
		_link_ctx[-1]["quad"] = true
	_push("四岔判断")
	var ok := super(p, t, q, u)
	_pop()
	if not _link_ctx.is_empty():
		_link_ctx[-1]["quad"] = false
		_link_ctx[-1]["after_quad"] = true
	return ok


func _crossers(a: int, b: int, ignore: Dictionary) -> Array[MapEdge]:
	if not _in:
		return super(a, b, ignore)
	var row := _ring_row(maxi(_ring_of(a), _ring_of(b)))
	if detail:
		var key := "%d-%d|%s|%d" % [mini(a, b), maxi(a, b), ",".join(_sorted_str(ignore.keys())), _graph.edges.size()]
		if _seen_cross.has(key):
			row["repeat_cross"] = int(row["repeat_cross"]) + 1
		_seen_cross[key] = true
		_count_scan(a, b, row)
	_push("交叉判断")
	var out := super(a, b, ignore)
	_pop()
	row["cross_calls"] = int(row["cross_calls"]) + 1
	row["edges_scanned"] = int(row["edges_scanned"]) + _graph.edges.size()
	row["hits"] = int(row["hits"]) + out.size()
	var role := "cross_main"
	if not _link_ctx.is_empty():
		var c: Dictionary = _link_ctx[-1]
		if bool(c["quad"]):
			role = "cross_quad"
		elif int(c["main"]) >= 0:
			role = "cross_reroute"
		else:
			c["main"] = out.size()
	row[role] = int(row[role]) + 1
	return out


## 同一份筛选再走一遍，只数：同类（向内边）几条、再过环号几条（真正去算几何的）
func _count_scan(a: int, b: int, row: Dictionary) -> void:
	var ra := _ring_of(a)
	var rb := _ring_of(b)
	if ra == rb or mini(ra, rb) == 0:
		return
	var hi := maxi(ra, rb)
	for e in _graph.edges:
		if e.kind != &"radial":
			continue
		row["edges_kind"] = int(row["edges_kind"]) + 1
		var r1 := _ring_of(e.from_id)
		if r1 == hi or r1 == hi - 1:
			row["edges_rings"] = int(row["edges_rings"]) + 1


func _join(a: int, b: int, protect: bool) -> void:
	if not _in:
		super(a, b, protect)
		return
	var row := _ring_row(maxi(_ring_of(a), _ring_of(b)))
	row["joins"] = int(row["joins"]) + 1
	_push("实际加边")
	super(a, b, protect)
	_pop()


static func _sorted_str(xs: Array) -> Array:
	var out: Array = xs.map(func(x: Variant) -> String: return str(x))
	out.sort()
	return out
