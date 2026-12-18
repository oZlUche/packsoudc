extends RefCounted
## MOD-284：地图岔路口合并与原边保留。小图：两组共边、只共顶点、线相交但不连通、同档并列、稀疏图、四岔优先、传送不算腿；
## 真图多种子与原 MapJunctions.find 一致、每条原边只画一次、关合并还原直连、逐点合法移动不变、读回一致。

const K := preload("res://core/run/mod_284/mod284_keys.gd")
const M := preload("res://core/run/mod_284/mod284_draw.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


## n 个点（tier 由 tiers 给，缺省 0），edges = [[a, b], …]；第三项为真 = 传送
static func _g(n: int, edges: Array, tiers: Array = []) -> MapGraph:
	var g := MapGraph.new()
	for i in n:
		var node := MapNode.new()
		node.id = i
		node.type = &"search"
		node.tier = int(tiers[i]) if i < tiers.size() else 0
		g.add_node(node)
	for e in edges:
		var edge := g.connect_nodes(int(e[0]), int(e[1]))
		if e.size() > 2 and bool(e[2]):
			edge.kind = MapEdge.PORTAL
	return g


static func _once(p: Dictionary) -> bool:
	for v in M.draw_counts(p).values():
		if int(v) != 1:
			return false
	return true


static func _moves(g: MapGraph) -> String:
	var out := []
	for id in g.node_ids():
		out.append([id, MapNavigator.available_moves(g, id)])
	return JSON.stringify(out)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-284 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 0}) == {"on": false, "why": "bad_value"}, "数字：只停这一项")
	t.check(M.plan(_g(3, [[0, 1], [1, 2], [0, 2]]), true, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-284 · 小图：共边、共顶点、相交不连通、同档并列、稀疏、四岔优先、传送不算腿")
	# 两组共边：0-1-2 与 1-2-3 共 1-2；外圈 tier 0，3 号 tier 2 → 1-2-3 先
	var g := _g(4, [[0, 1], [0, 2], [1, 2], [1, 3], [2, 3]], [0, 0, 0, 2])
	var p := M.plan(g)
	t.eq(p["tris"], [[1, 2, 3]], "共边：tier 和高的那组先占，另一组让出")
	t.eq(p["lines"], ["0:1", "0:2"], "让出的那组剩两条单独画")
	t.check(_once(p), "每条原边只画一次")
	t.eq(p["tris"], MapJunctions.find(g)["tris"], "与原入口一致")
	# 同档并列：tier 全 0 → 字典序小的 [0,1,2] 先
	var g2 := _g(4, [[0, 1], [0, 2], [1, 2], [1, 3], [2, 3]])
	t.eq(M.plan(g2)["tris"], [[0, 1, 2]], "同档并列：按 id 字典序")
	# 只共顶点：0-1-2 与 2-3-4 只共 2 号
	var g3 := _g(5, [[0, 1], [0, 2], [1, 2], [2, 3], [2, 4], [3, 4]])
	var p3 := M.plan(g3)
	t.eq([p3["tris"], p3["lines"]], [[[0, 1, 2], [2, 3, 4]], []], "只共顶点：两个三岔都在、没有单独的线")
	t.check(_once(p3), "每条原边只画一次")
	# 线相交但不连通：0-1、2-3 两条，摆起来交叉也不算路口
	var g4 := _g(4, [[0, 1], [2, 3]])
	g4.get_node(0).layout = {"x": 0, "y": 0}
	g4.get_node(1).layout = {"x": 2, "y": 2}
	g4.get_node(2).layout = {"x": 0, "y": 2}
	g4.get_node(3).layout = {"x": 2, "y": 0}
	var p4 := M.plan(g4)
	t.eq([p4["quads"], p4["tris"], p4["lines"]], [[], [], ["0:1", "2:3"]], "相交不连通：两条线各画各的")
	# 稀疏：一条链
	var p5 := M.plan(_g(5, [[0, 1], [1, 2], [2, 3], [3, 4]]))
	t.eq([p5["tris"].size(), p5["lines"].size()], [0, 4], "稀疏图：没有路口，四条线")
	# 四岔优先：K4 → 一个四岔，不拆成三岔
	var k4 := _g(4, [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]])
	var p6 := M.plan(k4)
	t.eq([p6["quads"], p6["tris"], p6["lines"]], [[[0, 1, 2, 3]], [], []], "四点两两相连：一个四岔")
	t.check(_once(p6) and (p6["rows"] as Array).all(func(r: Dictionary) -> bool: return r["as"] == "quad" and int(r["group"]) == 0), "六条边都归这个四岔")
	# 传送不算腿：0-1、1-2 普通，0-2 传送 → 不成三岔，传送照画
	var g7 := _g(3, [[0, 1], [1, 2], [0, 2, true]])
	var p7 := M.plan(g7)
	t.eq([p7["tris"], p7["lines"]], [[], ["0:1", "1:2", "0:2"]], "传送不算路口的腿")
	t.check(((p7["rows"] as Array)[2] as Dictionary)["portal"], "传送那条标出来")
	t.eq(M.phantom_legs(g, p) + M.phantom_legs(k4, p6), [] as Array[String], "路口每条腿都是真边")


static func run_merge_off(t: TestCase) -> void:
	t.begin("MOD-284 · 关合并：还原直连边，所有原边各画一次")
	var k4 := _g(4, [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]])
	var p := M.plan(k4, false)
	t.eq([p["quads"], p["tris"], (p["lines"] as Array).size()], [[], [], 6], "没有路口、六条线")
	t.check(_once(p) and (p["rows"] as Array).all(func(r: Dictionary) -> bool: return r["as"] == "line"), "每条一次、都是线")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-284 · 真图：多种子与原入口一致、每条原边只画一次、合法移动不变、读回一致、改图判旧")
	var c := NodeScreens._content()
	var bad := 0
	var juncs := 0
	var seeds := 0
	for seed_ in [1, 2, 3, 5, 8, 13]:
		var run := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets)
		if run == null:
			continue
		seeds += 1
		var g := run.map
		var moves := _moves(g)
		var dump := JSON.stringify(g.to_dict())
		var p := M.plan(g)
		var orig := MapJunctions.find(g)
		if p["quads"] != orig["quads"] or p["tris"] != orig["tris"] or p["edge_keys"] != orig["edge_keys"]:
			bad += 1
		if not _once(p) or not M.phantom_legs(g, p).is_empty():
			bad += 1
		var covered := 0
		for r in p["rows"]:
			if r["as"] != "line":
				covered += 1
		if covered != (orig["edge_keys"] as Dictionary).size() or (p["lines"] as Array).size() + covered != g.edges.size():
			bad += 1
		var off := M.plan(g, false)
		if (off["lines"] as Array).size() != g.edges.size() or not _once(off):
			bad += 1
		if _moves(g) != moves or JSON.stringify(g.to_dict()) != dump:
			bad += 1
		var back := MapGraph.from_dict(JSON.parse_string(dump))
		var pb := M.plan(back)
		if pb["quads"] != p["quads"] or pb["tris"] != p["tris"] or pb["lines"] != p["lines"] or _moves(back) != moves:
			bad += 1
		juncs += (p["quads"] as Array).size() + (p["tris"] as Array).size()
		if not M.still_valid(g, p):
			bad += 1
	t.check(seeds >= 5, "开了 %d 局" % seeds)
	t.eq(bad, 0, "逐局：路口与原入口相同、每条原边一次、腿都是真边、关合并全是线、移动与图不变、读回一致")
	t.check(juncs > 0, "真图里有路口（%d 个）" % juncs)
	var g9 := _g(3, [[0, 1], [1, 2]])
	var p9 := M.plan(g9)
	g9.connect_nodes(0, 2)
	t.check(not M.still_valid(g9, p9), "加一条边：旧结果判旧")
	t.eq(M.plan(g9)["tris"], [[0, 1, 2]], "重算后成三岔")
