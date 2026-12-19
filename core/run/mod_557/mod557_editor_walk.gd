## MOD-557：拿**实际的地图编辑器**（调用方传进来的实例，本卡不认它的类）依次改区、连边、拆边、移除边、删点，
## 每一步之后用 [Mod557ZoneMirror] 从节点区号与现有道路独立重建成员和出入口，比编辑器写进图里的区表、危险档与校验提示；
## 记下出入口从哪个点挪到哪个点、是哪个动作挪的。最后按相反顺序做等价的撤回，看还剩哪些差。
## 只动编辑器手上那张图（调用方给的副本）；不改生成器，不写文件。
class_name Mod557EditorWalk
extends RefCounted

const M := preload("res://core/run/mod_557/mod557_zone_mirror.gd")


## 在自由模式真实配置的种子里找一张合适的图：某片区至少两个口、第一个口至少两条对外的普通路、还有不是口的成员。
## 返回 {graph, seed, zone, tries} 或空
static func pick_map(cfg: RingMapConfig, seed0: int, seeds: int) -> Dictionary:
	for s in range(seed0, seed0 + seeds):
		var g := build_like_generate(cfg, s)
		if g == null:
			continue
		var mirror := M.rebuild(g)
		for z in mirror:
			var info: Dictionary = mirror[z]
			if (info.gates as Array).size() < 2 or (info.portal_gates as Array).size() > 0:
				continue
			if int(info.out_edges[int(info.gates[0])]) < 2:
				continue
			if (info.members as Array).size() - (info.gates as Array).size() < 2:
				continue
			return {"graph": g, "seed": s, "zone": int(z)}
	return {}


## 照生成器的重试法逐次 build（不经 generate：全失败时它会报错）
static func build_like_generate(cfg: RingMapConfig, s: int) -> MapGraph:
	var rng := RandomNumberGenerator.new()
	for i in MapGenerator.MAX_ATTEMPTS:
		var gen := RingMapGenerator.new()
		rng.seed = MapGenerator.derive_seed(s, i)
		var g := gen.build(cfg, rng)
		if g == null:
			continue
		var v := MapValidation.new()
		gen.validate(g, v)
		if v.ok():
			return g
	return null


## 一整套：载图 → 正向各步 → 反向撤回 → 另起一份删点。ed = 已进场景树的编辑器
static func walk(ed: Object, g: MapGraph, zid: int) -> Dictionary:
	ed.call("_set_graph", g)
	var graph: MapGraph = ed.call("graph")
	var base := M.snapshot(graph)
	var rows: Array = [_row(ed, "载图", "载入（与读预设同一步）", true, {}, null)]
	var plan := _plan(graph, zid)
	var undo: Array = []
	for st in plan:
		var before := M.snapshot(graph)
		var inv := _inverse(ed, graph, st)
		var got: Variant = _act(ed, graph, st)
		undo.push_front(inv)
		rows.append(_row(ed, String(st.case), _say(st), got, rows[-1], before))
	var back: Array = []
	for st in undo:
		var got: Variant = _act(ed, graph, st)
		back.append(_row(ed, "撤回", _say(st), got, back[-1] if not back.is_empty() else rows[-1], null))
	var left := M.diff(base, M.snapshot(graph))
	return {"rows": rows, "back": back, "left": left, "plan": plan, "zone": zid}


## 另一份同图：删掉一个口（编辑器只有删点、加点，加回来是新编号，没有等价撤回）
static func walk_delete(ed: Object, g: MapGraph, zid: int) -> Dictionary:
	ed.call("_set_graph", g)
	var graph: MapGraph = ed.call("graph")
	var first := _row(ed, "载图", "载入", true, {}, null)
	var gate := int((M.rebuild(graph)[zid].gates as Array)[0])
	ed.call("delete_node", gate)
	var row := _row(ed, "删点", "删掉口 %d（连同它的路）" % gate, true, first, null)
	return {"rows": [first, row], "gate": gate}


## 正向的步子。每步 {case, op, args…}
static func _plan(g: MapGraph, zid: int) -> Array:
	var info: Dictionary = M.rebuild(g)[zid]
	var ids: Array = info.members
	var gates: Array = info.gates
	var g_a := int(gates[0])
	var g_b := int(gates[1])
	var inner: Array = []
	for id in ids:
		if not gates.has(id):
			inner.append(int(id))
	var a_edges := _outside_edges(g, ids, g_a)
	var b_edges := _outside_edges(g, ids, g_b)
	var out_a := (a_edges[0] as MapEdge).other(g_a)
	# 传送的另一头：区外、和成员都不挨着、不是出生点与核心的第一个点
	var far := -1
	for id in g.node_ids():
		if ids.has(id) or g.entry_ids.has(id) or g.get_node(id).type == &"core":
			continue
		var touches := false
		for m in ids:
			if g.edge_between(int(m), id) != null:
				touches = true
		if not touches:
			far = id
			break
	# 编号比全部成员都小、危险不到 2 的区外点（拿来看「危险档只认第一个成员」）
	var low := -1
	for id in g.node_ids():
		if id < int(ids[0]) and g.get_node(id).danger < 2 and g.get_node(id).zone == 0 \
				and not g.entry_ids.has(id) and g.get_node(id).type != &"core":
			low = id
			break
	var plan: Array = []
	for n in a_edges.size():
		var e: MapEdge = a_edges[n]
		var last := n == a_edges.size() - 1
		plan.append({"case": "最后一条边移除" if last else "同门多边", "op": "remove_edge", "a": e.from_id, "b": e.to_id})
	plan.append({"case": "跨区换点", "op": "toggle", "a": int(inner[0]), "b": out_a, "portal": false})
	plan.append({"case": "普通路与传送边并存", "op": "toggle", "a": int(inner[1]), "b": far, "portal": true, "cost": 2})
	for e in b_edges:
		plan.append({"case": "普通路与传送边并存", "op": "toggle", "a": (e as MapEdge).from_id, "b": (e as MapEdge).to_id, "portal": false})
	plan.append({"case": "普通路与传送边并存", "op": "toggle", "a": int(inner[0]), "b": out_a, "portal": false})
	plan.append({"case": "普通路与传送边并存", "op": "toggle", "a": int(inner[1]), "b": far, "portal": false})
	if low >= 0:
		plan.append({"case": "危险档", "op": "zone", "id": low, "zone": zid})
		plan.append({"case": "危险档", "op": "zone", "id": low, "zone": 0})
	plan.append({"case": "成员换区", "op": "zone", "id": int(inner[0]), "zone": zid + 1})
	var rest: Array = []
	for id in ids:
		if int(id) != int(inner[0]):
			rest.append(int(id))
	for n in rest.size():
		plan.append({"case": "最后一名成员移出" if n == rest.size() - 1 else "成员移出", "op": "zone", "id": int(rest[n]), "zone": 0})
	return plan


static func _outside_edges(g: MapGraph, ids: Array, gate: int) -> Array:
	var out: Array = []
	for e in g.edges_of(gate):
		if not ids.has(e.other(gate)):
			out.append(e)
	return out


## 这一步的等价撤回（做之前先看清楚）
static func _inverse(ed: Object, g: MapGraph, st: Dictionary) -> Dictionary:
	match String(st.op):
		"zone":
			return {"case": "撤回", "op": "zone", "id": int(st.id), "zone": g.get_node(int(st.id)).zone}
		_:
			var e := g.edge_between(int(st.a), int(st.b))
			if e == null:
				# 现在没路：这一步是连上，撤回就是再点一次（编辑器有路就拆）
				return {"case": "撤回", "op": "toggle", "a": int(st.a), "b": int(st.b), "portal": bool(ed.get("portal_mode"))}
			# 现在有路：这一步会拆掉它，撤回按原样的种类再连（传送要切传送模式、填回原代价）
			return {"case": "撤回", "op": "toggle", "a": int(st.a), "b": int(st.b), "portal": e.is_portal(), "cost": e.action_cost}


static func _act(ed: Object, g: MapGraph, st: Dictionary) -> Variant:
	match String(st.op):
		"remove_edge":
			ed.call("remove_edge", g.edge_between(int(st.a), int(st.b)))
			return true
		"zone":
			ed.call("set_node_zone", int(st.id), int(st.zone))
			return true
		_:
			ed.set("portal_mode", bool(st.get("portal", false)))
			if st.has("cost"):
				ed.set("portal_cost", int(st.cost))
			var r: Variant = ed.call("toggle_edge", int(st.a), int(st.b))
			ed.set("portal_mode", false)
			ed.set("portal_cost", 1)
			return r


static func _say(st: Dictionary) -> String:
	match String(st.op):
		"remove_edge":
			return "移除边 %d-%d" % [int(st.a), int(st.b)]
		"zone":
			return "点 %d 改到区 %d" % [int(st.id), int(st.zone)]
		_:
			return "%s连边开关 %d-%d%s" % ["传送模式 " if bool(st.get("portal", false)) else "",
				int(st.a), int(st.b), "（代价 %d）" % int(st.cost) if st.has("cost") and bool(st.get("portal", false)) else ""]


## 一步之后的一行：成员表、独立重建与编辑器区表、危险档、区提示（自己算的 / 编辑器给的）、全部提示的增减、口的迁移
static func _row(ed: Object, case_name: String, act: String, got: Variant, prev: Dictionary, _before: Variant) -> Dictionary:
	var g: MapGraph = ed.call("graph")
	var mirror := M.rebuild(g)
	var kept := M.stored(g)
	var result: Dictionary = ed.call("validation")
	var hints: Array = []
	for f in M.all_failures(result):
		hints.append("%s %s" % ["✗" if bool(f.blocking) else "!", String(f.message)])
	var own := M.own_zone_rules(g, mirror)
	var theirs := M.editor_zone_rules(result)
	var same_table := true
	for z in mirror:
		var k: Dictionary = kept.get(z, {})
		if k.is_empty() or str(k.members) != str(mirror[z].members) or str(k.gates) != str(mirror[z].gates):
			same_table = false
	if kept.size() != mirror.size():
		same_table = false
	var moves := {}
	var prev_mirror: Dictionary = prev.get("mirror", {})
	for z in _union(prev_mirror.keys(), mirror.keys()):
		var was: Array = (prev_mirror[z].gates as Array) if prev_mirror.has(z) else []
		var now: Array = (mirror[z].gates as Array) if mirror.has(z) else []
		var gone: Array = []
		var fresh: Array = []
		for id in was:
			if not now.has(id):
				gone.append(id)
		for id in now:
			if not was.has(id):
				fresh.append(id)
		if not gone.is_empty() or not fresh.is_empty():
			moves[z] = {"gone": gone, "new": fresh}
	var prev_hints: Array = prev.get("hints", [])
	var added: Array = []
	var removed: Array = []
	for h in hints:
		if not prev_hints.has(h):
			added.append(h)
	for h in prev_hints:
		if not hints.has(h):
			removed.append(h)
	# 区表里的口数 不等于 提示数口用的普通路口数（传送口进区表、不进提示）；危险档混了、编号最小的不到 2（整片区提示不出），
	# muted = 改按最高危险判档会多出来的提示
	var portal_gap: Array = []
	var silenced: Array = []
	for z in mirror:
		var info: Dictionary = mirror[z]
		if kept.has(z) and (kept[z].gates as Array).size() != (info.road_gates as Array).size():
			portal_gap.append(int(z))
		if bool(info.mixed) and int(info.first_danger) < 2:
			silenced.append(int(z))
	var by_max := M.own_zone_rules(g, mirror, true)
	var muted: Array = []
	for k in by_max:
		if not own.has(k):
			muted.append(k)
	return {"case": case_name, "act": act, "got": got, "portal_gap": portal_gap, "silenced": silenced, "muted": muted, "mirror": mirror, "kept": kept, "same_table": same_table,
		"own_rules": own, "editor_rules": theirs, "same_rules": str(own) == str(theirs), "hints": hints,
		"added": added, "removed": removed, "moves": moves}


static func _union(a: Array, b: Array) -> Array:
	var out: Array = []
	for v in a + b:
		if not out.has(int(v)):
			out.append(int(v))
	out.sort()
	return out
