## MOD-557：用实际的地图编辑器改区、连边、拆边、移除边、删点，每一步之后从节点区号和现有道路独立重建成员与出入口，
## 比编辑器写进图里的区表、危险档和校验提示；再按相反顺序做等价撤回，看还剩什么差。
extends RefCounted

const SCENE := "res://ui/map_editor/map_editor.tscn"
const W := preload("res://core/run/mod_557/mod557_editor_walk.gd")
const M := preload("res://core/run/mod_557/mod557_zone_mirror.gd")


static func _cfg() -> RingMapConfig:
	return (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config


static func run_mirror_alone(t: TestCase) -> void:
	t.begin("MOD-557 · 独立重建：成员、口（普通路 / 传送分开）、危险档")
	var g := MapGraph.new()
	for id in 6:
		var n := MapNode.new()
		n.id = id
		n.zone = 3 if id >= 3 else 0
		n.danger = 2 if id >= 3 else 0
		g.add_node(n)
	g.connect_nodes(0, 3)
	g.connect_nodes(1, 3)
	g.connect_nodes(3, 4)
	g.connect_nodes(4, 5)
	g.connect_nodes(2, 5, MapEdge.PORTAL, 2)
	var m := M.rebuild(g)
	t.eq(m[3].members, [3, 4, 5], "成员按编号")
	t.eq(m[3].gates, [3, 5], "口 = 区内一头连着区外的点")
	t.eq(m[3].road_gates, [3], "普通路的口")
	t.eq(m[3].portal_gates, [5], "传送的口单列")
	t.eq(int(m[3].out_edges[3]), 2, "同一个口两条对外的路只算一个口")
	t.eq(M.own_zone_rules(g, m), [], "3 个点、1 个普通路口、连成一片：不该有提示")
	g.get_node(3).danger = 1
	m = M.rebuild(g)
	t.check(bool(m[3].mixed) and int(m[3].first_danger) == 1, "危险档混了，编号最小的是 1")
	t.eq(M.zone_in("高危区 12 内部断成了几片"), 12, "提示里读得出区号")
	t.eq(M.zone_in("没有区"), -1, "读不出返回 -1")


static func frame_editor_walk(t: TestCase, root: Window) -> void:
	t.begin("MOD-557 · 实际编辑器逐步改区改边：区表、危险档、提示、撤回")
	var pick := W.pick_map(_cfg(), 1, 10)
	t.check(not pick.is_empty(), "自由模式真实配置里找得到有两个口的区（种子 %s）" % str(pick.get("seed")))
	if pick.is_empty():
		return
	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	var res := W.walk(ed, pick.graph, int(pick.zone))
	var z := int(pick.zone)
	var rows: Array = res.rows
	var all: Array = rows + res.back
	var table_ok := true
	var rules_ok := true
	for r in all:
		table_ok = table_ok and bool(r.same_table)
		rules_ok = rules_ok and bool(r.same_rules)
	t.check(table_ok, "每一步（%d 步，含撤回）编辑器写进图里的成员与口都等于独立重建" % all.size())
	t.check(rules_ok, "每一步区规矩的三条提示都等于自己算的")
	t.check(ed.graph() == pick.graph, "编辑器改的就是传进去的那份（每次都是新 build 的副本）")

	var by_case := {}
	for r in rows:
		(by_case.get_or_add(r.case, []) as Array).append(r)
	var multi: Array = by_case["同门多边"]
	t.check(multi.size() >= 1, "同门多边做了 %d 步" % multi.size())
	for r in multi:
		t.check((r.moves as Dictionary).is_empty(), "%s：口没动" % r.act)
	var last: Dictionary = by_case["最后一条边移除"][0]
	var first_gate := int(rows[0].mirror[z].gates[0])
	t.eq(last.moves[z].gone, [first_gate], "最后一条对外的路拆掉，口 %d 没了" % first_gate)
	var swap: Dictionary = by_case["跨区换点"][0]
	t.eq((swap.moves[z].new as Array).size(), 1, "跨区换点：新口出现在连上的成员上")
	t.eq(swap.moves[z].gone, [], "跨区换点：别的口不动")
	var both: Array = by_case["普通路与传送边并存"]
	t.check(not (both[0].mirror[z].portal_gates as Array).is_empty(), "传送连上：口表里多了一个只靠传送的口")
	var portal_only := false
	for r in both:
		if (r.mirror[z].road_gates as Array).is_empty() and not (r.mirror[z].portal_gates as Array).is_empty():
			portal_only = true
			t.eq(r.kept[z].gates, r.mirror[z].portal_gates, "普通路全拆后，区表里的口只剩传送那个")
			t.check((r.editor_rules as Array).has("zone_gate:%d" % z), "同时提示却说这片区 0 个出入口（提示只数普通路）")
			t.eq(r.portal_gap, [z], "区表和提示对口数说法不一，记下")
	t.check(portal_only, "做出了只剩传送口的一步")
	t.eq(both[-1].mirror[z].gates, [], "传送也拆掉：区表一个口都没有")
	t.check(not bool(both[-1].got), "非传送模式点开关，把传送拆掉了（返回不再相连）")
	if by_case.has("危险档"):
		var low: Dictionary = by_case["危险档"][0]
		t.eq(int(low.mirror[z].first_danger), 0, "编号更小的低危点进区：排第一的危险成了 0")
		t.eq(low.editor_rules, [], "整片区不再按高危区查，0 个出入口的提示也跟着没了")
		t.eq(low.silenced, [z], "危险档混了、提示静音，记下")
		t.check((low.muted as Array).has("zone_connected:%d" % z), "按最高危险判档本该提示区内断开（那个点不挨着区）：%s" % str(low.muted))
		t.check((by_case["危险档"][1].editor_rules as Array).has("zone_gate:%d" % z), "移回去，提示回来")
	var out_last: Dictionary = by_case["最后一名成员移出"][0]
	t.check(not out_last.kept.has(z) and not out_last.mirror.has(z), "最后一名成员移出：这片区从区表里没了")
	var moved: Dictionary = by_case["成员换区"][0]
	t.check(moved.kept.has(z + 1) and (moved.kept[z + 1].members as Array).size() == 1, "成员换到新区号：新区一个点")
	var left: Dictionary = res.left
	t.eq(left.nodes, [], "撤回后：点的区与危险都回到原样")
	t.eq(left.edges_gone, [], "撤回后：没有少路（种类、代价、方向、布局都对得上）")
	t.eq(left.edges_new, [], "撤回后：没有多路")
	t.eq(left.zones, [], "撤回后：区表回到原样")
	t.check(bool(left.order), "唯一剩下的差：重连的路排到了边表末尾")

	var d := W.walk_delete(ed, W.build_like_generate(_cfg(), int(pick.seed)), z)
	var del: Dictionary = d.rows[1]
	t.check(bool(del.same_table), "删掉一个口：区表等于独立重建")
	t.check(not (del.kept[z].members as Array).has(int(d.gate)), "删掉的口从成员里没了")
	t.check(not (del.kept[z].gates as Array).has(int(d.gate)), "也从口表里没了")
	ed.queue_free()
