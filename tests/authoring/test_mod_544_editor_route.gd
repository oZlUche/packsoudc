## MOD-544：编辑器删点再添点后的旧路线引用。只在测试侧加载编辑器场景，通过它公开的 delete_node / add_node_at / toggle_edge /
## clear_routes / validation 改图，再用 Mod544Audit 对照编辑前的快照：同号新点是否被旧路线引用、每段路合不合法、区门、两类校验。
extends RefCounted

const SCENE := "res://ui/map_editor/map_editor.tscn"
const K := preload("res://core/run/mod_544/mod544_keys.gd")
const A := preload("res://core/run/mod_544/mod544_audit.gd")


## 手绘图：两环，外环 8 个槽位放 1..6，内环 4 个槽位放 7、8、9；出生点 1、4，终点 9；
## 路线 0 = 1-2-3-7-9（出生点 1），路线 1 = 4-5-7-9（出生点 4），7 两路共用；高危区 1 = {6, 8}。
static func hand_graph() -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"ring"
	g.layout_meta = {"ring_count": 2, "ring_slots": {1: 4, 2: 8}, "edge_max_ring_offset": 1, "edge_max_slot_offset": 1, "fill_cap": 0.9}
	var at := {1: [2, 0], 2: [2, 1], 3: [2, 2], 4: [2, 4], 5: [2, 5], 6: [2, 6], 7: [1, 1], 8: [1, 3], 9: [1, 2]}
	for id in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		var n := MapNode.new()
		n.id = id
		n.type = &"spawn" if id == 1 or id == 4 else (&"core" if id == 9 else &"battle")
		n.layout = {"ring": at[id][0], "order": at[id][1], "kind": ""}
		n.content_seed = 1000 + id
		n.zone = 1 if id == 6 or id == 8 else 0
		g.add_node(n)
	for e in [[1, 2], [2, 3], [3, 7], [4, 5], [5, 7], [7, 9], [5, 6], [6, 8], [8, 9], [1, 3]]:
		g.connect_nodes(e[0], e[1])
	g.entry_ids = [1, 4] as Array[int]
	g.goal_ids = [9] as Array[int]
	g.routes = [{"node_ids": [1, 2, 3, 7, 9], "entry_id": 1, "style": "hand"}, {"node_ids": [4, 5, 7, 9], "entry_id": 4, "style": "hand"}] as Array[Dictionary]
	g.zones = {1: {"node_ids": [6, 8], "gate_ids": [6, 8]}}
	return g


static func checks(ed) -> Dictionary:
	var r: Dictionary = ed.validation()
	var blocking: Array = []
	for f in (r.blocking as MapValidation).failures:
		if not blocking.has(String(f.rule)):
			blocking.append(String(f.rule))
	var advisory: Array = []
	for f in r.advisory:
		if not advisory.has(String(f.rule)):
			advisory.append(String(f.rule))
	blocking.sort()
	advisory.sort()
	return {"blocking": blocking, "advisory": advisory}


static func open(root: Node, which: String, p_seed: int = 0) -> Node:
	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	if which == "hand":
		ed._set_graph(hand_graph())
	elif p_seed > 0:
		ed._seed_box.value = p_seed
		ed.generate()
	return ed


## 要删的点：入口 / 中段（只在一条路线上、不是出生点也不是终点）/ 两路共用点（先找不是终点的，没有就取共用的终点）/ 区门
static func pick(g: MapGraph, kind: String) -> int:
	var on := {}
	for ri in g.routes.size():
		for id in g.routes[ri].get("node_ids", []):
			(on.get_or_add(int(id), []) as Array).append(ri)
	match kind:
		"entry":
			return int(g.routes[0].get("entry_id", -1)) if not g.routes.is_empty() else -1
		"middle":
			var ids: Array = g.routes[0].get("node_ids", [])
			for k in range(ids.size() >> 1, ids.size()):
				var id := int(ids[k])
				if (on[id] as Array).size() == 1 and not g.entry_ids.has(id) and not g.goal_ids.has(id):
					return id
		"shared":
			var ids2: Array = on.keys()
			ids2.sort()
			for id in ids2:
				if (on[id] as Array).size() >= 2 and not g.entry_ids.has(id) and not g.goal_ids.has(id):
					return id
			# 生成图的路线只在终点（核心）汇合：退而取共用的终点
			for id in ids2:
				if (on[id] as Array).size() >= 2 and not g.entry_ids.has(id):
					return id
		"gate":
			var zs: Array = g.zones.keys()
			zs.sort()
			for z in zs:
				var gates: Array = g.zones[z].get("gate_ids", [])
				if not gates.is_empty():
					return int(gates[0])
	return -1


## 一次完整编辑：选中 X → 删 X →（清路线）→ 在原槽位或别的槽位添点 →（接回原来的邻居）。每步拍一张对照
static func scenario(root: Node, which: String, kind: String, slot_mode: String, link: bool, clear: bool, p_seed: int = 0) -> Dictionary:
	var ed = open(root, which, p_seed)
	var g: MapGraph = ed.graph()
	var x := pick(g, kind)
	if x < 0:
		ed.free()
		return {"none": true}
	var before := A.snap(g)
	var nbs: Array = g.neighbors(x)
	var out := {"x": x, "neighbors": nbs, "before_checks": checks(ed), "before": A.audit(before, g, checks(ed))}
	ed.select(x)
	out.sel_before = ed.selected_id()
	ed.delete_node(x)
	out.sel_after_delete = ed.selected_id()
	out.deleted = A.audit(before, g, checks(ed))
	if clear:
		ed.clear_routes()
		out.cleared = A.audit(before, g, checks(ed))
	var want: Dictionary = before.nodes[x]
	var slots: Array = MapLayout.for_graph(g).free_slots(g, Rect2(0, 0, 800, 800))
	var slot := {}
	for s in slots:
		var same: bool = int(s.layout.ring) == int(want.ring) and int(s.layout.order) == int(want.order)
		if (slot_mode == "same") == same and (slot_mode == "same" or int(s.layout.ring) == int(want.ring) or slot.is_empty()):
			slot = s
			if slot_mode == "same" or int(s.layout.ring) == int(want.ring):
				break
	out.slot = [int(slot.layout.ring), int(slot.layout.order)] if not slot.is_empty() else []
	var nid: int = ed.add_node_at(slot)
	out.new_id = nid
	out.next_free_before = x
	out.sel_after_add = ed.selected_id()
	out.added = A.audit(before, g, checks(ed))
	if link:
		for nb in nbs:
			if g.has_node(int(nb)):
				ed.toggle_edge(nid, int(nb))
		out.linked = A.audit(before, g, checks(ed))
	out.final_routes = g.routes.size()
	ed.free()
	return out


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "off"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


static func _route_stale(a: Dictionary) -> Array:
	return a.routes.map(func(r): return r.stale)


static func _legal(a: Dictionary) -> Array:
	return a.routes.map(func(r): return r.legal)


static func _tn(a: Dictionary) -> int:
	return int(a.through_new)


static func frame_hand_middle(t: TestCase, root: Window) -> void:
	t.begin("MOD-544 · 手绘图删中段点再添点")
	var r := scenario(root, "hand", "middle", "same", true, false)
	t.eq([r.x, r.neighbors], [3, [1, 2, 7]], "删路线 0 中段的 3（邻居 1、2、7）")
	t.eq(_legal(r.before) + r.before.blocking, [true, true], "编辑前两条路线逐段合法，公共校验通过")
	t.eq([r.sel_before, r.sel_after_delete], [3, -1], "选中 3 后删掉：选择清空")
	t.eq(_route_stale(r.deleted), [[[3, "missing"]], []], "路线 0 仍引用已删的 3")
	t.eq(r.deleted.routes[0].legs.filter(func(l): return l[2] != "ok"), [[2, 3, "missing_node", false], [3, 7, "missing_node", false]], "2-3、3-7 两段缺点")
	t.eq(r.deleted.blocking, [], "公共校验不看路线：删了路线上的点照样通过")
	t.eq([r.new_id, r.slot, r.sel_after_add], [3, [2, 2], 3], "在原槽位添点：拿到同号 3，自动选中")
	t.eq(_route_stale(r.added), [[[3, "reborn_same_slot"]], []], "旧路线现在引用的是同号新点")
	t.eq(r.added.routes[0].legs.filter(func(l): return l[2] != "ok"), [[2, 3, "no_edge", true], [3, 7, "no_edge", true]], "未接边：两段点在、没有路")
	t.eq(r.added.blocking, ["isolated", "reachable"], "未接边时公共校验拦孤立点")
	t.eq([_legal(r.linked), _tn(r.linked), r.linked.blocking], [[true, true], 2, []], "接回 1、2、7 后：旧路线逐段合法、有 2 段经过新点上色，公共校验通过")
	t.eq(r.linked.advisory, r.before.advisory, "形态提示也没有多出任何一条：同号新点被旧路线悄悄接上")
	var o := scenario(root, "hand", "middle", "other", true, false)
	t.eq([o.new_id, o.slot], [3, [2, 3]], "在别的槽位添点：还是同号 3")
	t.eq(_route_stale(o.linked), [[[3, "reborn_other_slot"]], []], "旧路线引用了挪了位置的新点")
	t.eq([_legal(o.linked), _tn(o.linked), o.linked.blocking], [[true, true], 2, []], "接回后逐段合法、2 段上色、公共校验通过")
	var c := scenario(root, "hand", "middle", "same", true, true)
	t.eq([c.cleared.routes.size(), c.linked.routes.size(), c.final_routes], [0, 0, 0], "先清路线：之后不再有任何引用")
	t.eq(c.linked.blocking, [], "清路线不影响公共校验")


static func frame_hand_entry_shared_gate(t: TestCase, root: Window) -> void:
	t.begin("MOD-544 · 手绘图删入口、共用点与区门")
	var e := scenario(root, "hand", "entry", "same", true, false)
	t.eq([e.x, e.deleted.routes[0].entry, e.added.routes[0].entry], [1, [1, "missing"], [1, "not_entry"]], "删出生点 1：路线 0 的出生点先是已删，添回同号后是个普通点")
	t.eq([_legal(e.linked), e.linked.blocking], [[true, true], []], "接回后路线逐段合法、公共校验通过，但出生点 1 不再是出生点")
	var s := scenario(root, "hand", "shared", "same", true, false)
	t.eq([s.x, _route_stale(s.deleted)], [7, [[[7, "missing"]], [[7, "missing"]]]], "删两路共用的 7：两条路线都断")
	t.eq([_legal(s.linked), _tn(s.linked)], [[true, true], 4], "添回接上：两条路线都经过新点，4 段上色")
	var so := scenario(root, "hand", "shared", "other", true, false)
	t.eq([so.slot, _route_stale(so.linked)[0]], [[1, 0], [[7, "reborn_other_slot"]]], "换到内环另一个槽位：两条路线跟着挪过去")
	var g := scenario(root, "hand", "gate", "same", true, false)
	t.eq([g.x, g.before.zones[1].gates, g.deleted.zones[1].gates], [6, [6, 8], [8]], "删区门 6：区 1 只剩 8 当门")
	t.check(g.deleted.zones[1].match and g.linked.zones[1].match, "区门按成员与边重算 = 编辑器同步后的记录")
	t.eq([g.linked.zones[1].members, g.linked.zones[1].gates], [[8], [8]], "同号新点 6 不在区里：接回 5、8 后区还是只有 8")
	t.eq(_route_stale(g.linked), [[], []], "区门不在路线上：路线不受影响")
	var go := scenario(root, "hand", "gate", "other", true, false)
	t.check(go.linked.advisory.has("edge_crossing") and go.linked.blocking.is_empty(), "异槽接回出了交叉：只是形态提示，公共校验通过 %s" % str(go.linked.advisory))


static func frame_generated(t: TestCase, root: Window) -> void:
	t.begin("MOD-544 · 生成图删点再添点")
	var e := scenario(root, "gen", "entry", "same", true, false)
	t.eq([e.x, e.new_id, e.sel_after_delete, e.sel_after_add], [1, 1, -1, 1], "删出生点 1 再在原槽位添：同号 1，选择清空后选中新点")
	t.eq([e.added.routes[0].entry, _legal(e.linked)[0], e.linked.blocking], [[1, "not_entry"], true, []], "接回后路线 0 逐段合法、公共校验通过，出生点 1 已不是出生点")
	var m := scenario(root, "gen", "middle", "same", true, false)
	t.eq([m.x, m.new_id, _route_stale(m.linked)[0], _tn(m.linked)], [27, 27, [[27, "reborn_same_slot"]], 2], "删中段 27：同号新点被旧路线引用，2 段上色")
	t.eq([m.added.blocking, m.linked.blocking, m.linked.advisory], [["isolated", "reachable"], [], []], "未接边拦孤立；接上后两类提示都没有")
	var mo := scenario(root, "gen", "middle", "other", true, false)
	t.eq([mo.slot, mo.linked.blocking], [[2, 2], []], "异槽接回：公共校验通过")
	t.check(mo.linked.advisory.has("edge_length") and mo.linked.advisory.has("edge_crossing"), "形态提示报路太长、交叉，但不提路线 %s" % str(mo.linked.advisory))
	var s := scenario(root, "gen", "shared", "other", true, false)
	t.eq([s.x, s.new_id, s.slot], [0, 37, [1, 4]], "生成图的路线只在核心 0 汇合；删掉后新点从 1 起找空号，拿到 37，不会是 0")
	t.eq([_route_stale(s.linked)[0], s.linked.blocking], [[[0, "missing"]], ["goals"]], "两条路线一直引用已删的 0；终点没了，公共校验拦下")
	var ss := scenario(root, "gen", "shared", "same", true, false)
	t.eq([ss.slot, ss.new_id], [[], -1], "核心在第 0 环没有空位：原槽位添不回去")
	var g := scenario(root, "gen", "gate", "same", true, false)
	t.eq([g.x, g.before.zones[1].gates, g.deleted.zones[1].gates], [17, [17], []], "删区 1 唯一的门 17：区没有门")
	t.eq([g.deleted.blocking, g.deleted.advisory.has("zone_gate")], [["reachable"], true], "区内点走不到：公共校验拦；没门只是形态提示")
	t.eq([g.linked.zones[1].gates, g.linked.blocking], [[8], []], "同号新点 17 在区外，接回后 8 成了门，公共校验通过")
	t.check(g.linked.zones[1].match, "区门重算 = 编辑器记录")
