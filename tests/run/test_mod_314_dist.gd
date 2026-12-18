extends RefCounted
## MOD-314：地图最近目标与单向路距离。不对称小图（单向路、零费传送、三费单边、只进不出、只出不进）与 free_mode 实图：
## 同距不同编号、脚下即目标、无目标、反向不可达、多源扩散与玩家方向的差异、原始类型与已改型；逐点步数、行动点与可走集合。

const K := preload("res://core/run/mod_314/mod314_keys.gd")
const M := preload("res://core/run/mod_314/mod314_dist.gd")


## 1 出生、2 战、3 商、4 战、5 战、6 商、7 战、8 战
## 1-2；2→3（单向）；3-4；1~5 传送 0 费；5→6 三费单向；7→2 只进；3→8 只出
static func _small() -> MapGraph:
	var g := MapGraph.new()
	var types := {1: &"spawn", 2: &"battle", 3: &"shop", 4: &"battle", 5: &"battle", 6: &"shop", 7: &"battle", 8: &"battle"}
	for id in types:
		var n := MapNode.new()
		n.id = id
		n.type = types[id]
		g.add_node(n)
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3).directed = true
	g.connect_nodes(3, 4)
	g.connect_nodes(1, 5, MapEdge.PORTAL, 0)
	g.connect_nodes(5, 6, &"", 3).directed = true
	g.connect_nodes(7, 2).directed = true
	g.connect_nodes(3, 8).directed = true
	g.entry_ids = [1] as Array[int]
	return g


static func _row(r: Dictionary, id: int) -> Dictionary:
	for row in r["rows"]:
		if int(row["id"]) == id:
			return row
	return {}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-314 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "1"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.forward(_small(), 1, -1, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.forward(_small(), 99)["why"], "no_node", "没有这个点")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-314 · 不对称小图：逐点步数与行动点、可走集合、同距不同编号、脚下即目标、无目标")
	var g := _small()
	var before := g.to_dict()
	var f := M.forward(g, 1, 1)
	var dm := MapNavigator.distance_map(g, 1)
	for row in f["rows"]:
		t.eq(row["steps"], int(dm.get(row["id"], -1)), "点 %d：步数与原 distance_map 同（%d）" % [row["id"], row["steps"]])
	t.eq([_row(f, 5)["steps"], _row(f, 5)["cost"]], [1, 0], "传送 0 费：一步、0 行动点")
	t.eq([_row(f, 6)["steps"], _row(f, 6)["cost"]], [2, 3], "三费单边：两步、3 行动点")
	t.eq([_row(f, 7)["steps"], _row(f, 8)["steps"]], [-1, 3], "7 只进不出到不了；8 从 3 走出去")
	t.eq(f["moves"], [2, 5], "可走集合 = 原 available_moves")
	var within: Array = f["rows"].filter(func(r: Dictionary) -> bool: return r["within"]).map(func(r: Dictionary) -> int: return r["id"])
	var ws: Array = MapNavigator.within_steps(g, 1, 1).keys()
	ws.sort()
	t.eq(within, ws, "一步之内与原 within_steps 同（%s）" % [ws])
	var e5: Dictionary = (f["edges"] as Array).filter(func(e: Dictionary) -> bool: return e["other"] == 5)[0]
	t.eq([e5["portal"], e5["cost"], e5["out"], e5["in"]], [true, 0, true, true], "1~5 是零费传送、双向")
	var n := M.nearest(g, 1, "shop")
	t.eq([n["id"], n["steps"], n["ties"]], [3, 2, [3, 6]], "同距两家商店：取编号小的 3，并列 3、6")
	t.check(n["same"], "与原 nearest_of_type 同")
	var here := M.nearest(g, 3, "shop")
	t.eq([here["id"], here["steps"]], [3, 0], "脚下即目标：0 步")
	t.check(here["same"], "与原版同")
	var none := M.nearest(g, 1, "core")
	t.eq([none["why"], none["id"], none["real"]["id"]], ["none", -1, -1], "无目标：-1，原版同")
	t.eq(g.to_dict(), before, "查询不改图")


static func run_reverse(t: TestCase) -> void:
	t.begin("MOD-314 · 多源扩散是「目标走到点」：单向路上和玩家能走的不同；有数不等于玩家走得到")
	var g := _small()
	var r := M.to_type(g, "shop")
	var orig := MapNavigator.distances_to_type(g, &"shop")
	for row in r["rows"]:
		t.eq(row["original"], int(orig.get(row["id"], -1)), "点 %d：原值照抄（%d）" % [row["id"], row["original"]])
	t.eq([_row(r, 2)["original"], _row(r, 2)["player"]], [-1, 1], "点 2：原值没有（单向路挡住扩散），玩家顺单向路 1 步到 3")
	t.eq([_row(r, 7)["original"], _row(r, 7)["player"]], [-1, 2], "点 7：原值没有，玩家 7→2→3 两步")
	t.eq([_row(r, 8)["original"], _row(r, 8)["player"], _row(r, 8)["false_reach"]], [1, -1, true], "点 8：原值 1，玩家出不去——反向距离不是可达证明")
	t.eq([_row(r, 3)["original"], _row(r, 3)["player"]], [0, 0], "目标自己 0")
	# 已改型
	g.get_node(2).content["resolved_type"] = "shop"
	var nr := M.nearest(g, 1, "shop", true)
	var no := M.nearest(g, 1, "shop", false)
	t.eq([nr["id"], nr["steps"]], [2, 1], "按已改型：2 变成了商店，1 步")
	t.eq([no["id"], no["steps"], no["real"]["id"]], [3, 2, 3], "按原始类型：仍是 3；原入口只认原始类型")
	t.check(not nr["same"], "已改型的结果与原入口不同（原入口不看 resolved_type）")
	var rr := M.to_type(g, "shop", true)
	t.eq(rr["targets"], [2, 3, 6], "已改型目标：2、3、6")
	t.eq(_row(rr, 1)["player"], 1, "点 1：按已改型 1 步")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-314 · 实图：从出生点逐点步数与原版同；撤离点最近与并列；无单向路时两种距离一致")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	var g := run.map
	var from: int = g.entry_ids[0]
	var f := M.forward(g, from)
	var dm := MapNavigator.distance_map(g, from)
	var ok := true
	for row in f["rows"]:
		if row["steps"] != int(dm.get(row["id"], -1)):
			ok = false
	t.check(ok, "实图 %d 个点：步数全与原 distance_map 同" % g.node_count())
	var directed := 0
	for e in g.edges:
		if e.directed:
			directed += 1
	for type in ["extract", "rest", "shop"]:
		var n := M.nearest(g, from, type)
		t.check(n["same"], "最近 %s：与原版同（%d，%d 步，并列 %s）" % [type, n["id"], n["steps"], n["ties"]])
		var r := M.to_type(g, type)
		var diffs := (r["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["differs"]).size()
		if directed == 0:
			t.eq(diffs, 0, "%s：没有单向路，两种距离一致" % type)
		else:
			t.check(true, "%s：有 %d 条单向路，差异 %d 处" % [type, directed, diffs])
