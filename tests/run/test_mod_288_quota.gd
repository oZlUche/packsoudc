## MOD-288 成组事件布点与全图限额（[Mod288Config] [Mod288Quota] [Mod288Run]）：手搭图 + 真实开局图（自由模式种子 4 / 11 / 14），
## 原 EventPlacer.fill_groups / used_counts / fill / pick_for；两组抢同一批点、预写事件占名额、普通表全部超额、候选不足、随机点后来揭开、
## 旧档补查与二次调用；比原图与副本的事件键、分组、返回数，原图与随机数不动。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


## 一条链：types[i]，tier = i，content_seed = 700 + i
static func _g(types: Array) -> MapGraph:
	var g := MapGraph.new()
	for i in types.size():
		var n := MapNode.new()
		n.id = i
		n.type = StringName(types[i])
		n.tier = i
		n.content_seed = 700 + i
		g.add_node(n)
		if i > 0:
			g.connect_nodes(i - 1, i)
	g.entry_ids = [0] as Array[int]
	g.goal_ids = [types.size() - 1] as Array[int]
	return g


static func _rules(groups: Dictionary = {}, caps: Dictionary = {"ev_a": 1, "ev_b": 1}) -> NodeRules:
	var r := NodeRules.new()
	r.events_by_type = {"event": {"ev_a": 1.0, "ev_b": 1.0}, "search": {"ev_s": 1.0}}
	r.event_max_per_map = caps
	r.event_groups = groups
	return r


## 原 fill 在一份副本上的结果（事件键、组名、返回数）
static func _orig(g: MapGraph, r: NodeRules) -> Array:
	var c := MapGraph.from_dict(g.to_dict())
	var n := EventPlacer.fill(c, r)
	return [Mod288Quota._events(c), Mod288Quota._groups_of(c), n]


static func _row(rep: Dictionary, gname: String) -> Dictionary:
	for r in rep["groups"]:
		if String(r["group"]) == gname:
			return r
	return {}


static func _why(rep: Dictionary, id: int) -> String:
	for r in rep["normal"]:
		if int(r["node"]) == id:
			return String(r["why"])
	return ""


static func _cap(rep: Dictionary, eid: String) -> Dictionary:
	for r in rep["caps"]:
		if String(r["event"]) == eid:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-288 · 开关：缺省开，关 / 非布尔只停明细（仍给原返回数与事件键），未知键留着，存读")
	t.eq(Mod288Config.from({}).why(), "", "缺省开")
	t.eq(Mod288Config.from({"events.quota_detail": false}).why(), "off", "关")
	t.eq(Mod288Config.from({"events.quota_detail": "yes"}).why(), "invalid", "非布尔")
	t.eq(Mod288Run.restore(Mod288Run.save(Mod288Config.from({"events.quota_detail": false}))).why(), "off", "存读")
	var g := _g(["event", "event", "event"])
	var r := _rules()
	var o := _orig(g, r)
	var rep := Mod288Quota.report(g, r, Mod288Config.from({"events.quota_detail": false}))
	t.eq([String(rep["why"]), int(rep["count"]), rep["events"], (rep["groups"] as Array).size()], ["plain:off", o[2], o[0], 0], "关：只给原结论")
	t.eq(Mod288Quota.report(null, r)["why"], "no_graph", "没图")
	t.eq(Mod288Quota.report(g, null)["why"], "no_rules", "没规则")


static func run_two_groups(t: TestCase) -> void:
	t.begin("MOD-288 · 两组抢同一批点：ga、gb 各要 2 个、只有 3 个事件点 —— 组名排序先 ga 拿 2 个，gb 只剩 1 个（差 1，pool_empty）；与原一致，原图不动")
	var g := _g(["battle", "event", "event", "event", "battle"])
	var r := _rules({"gb": {"max_per_map": 2, "events": {"g_b": 1.0}}, "ga": {"max_per_map": 2, "early": true, "events": {"g_a": 1.0}}})
	var before := g.to_dict()
	var o := _orig(g, r)
	var rep := Mod288Quota.report(g, r)
	t.check(bool(rep["ok"]), "与原 fill_groups / fill 对账无差：%s" % str(rep["diff"]))
	t.eq([rep["events"], rep["event_groups"], int(rep["count"])], [o[0], o[1], o[2]], "事件键、分组、返回数同原")
	var ga := _row(rep, "ga")
	var gb := _row(rep, "gb")
	t.eq([(rep["groups"] as Array)[0]["group"], int(ga["pool"]), (ga["placed"] as Array).size(), int(ga["short"])], ["ga", 3, 2, 0], "ga 先：3 个候选拿 2 个")
	t.eq([int(gb["pool"]), (gb["placed"] as Array).size(), int(gb["short"]), String(gb["stop"])], [1, 1, 1, "pool_empty"], "gb 只剩 1 个")
	for p in ga["placed"]:
		t.check(is_equal_approx(float(p["weight"]), pow(1.0 - float(p["depth"]), 2) + 0.05), "偏前期权重 = (1 − 深度)² + 0.05（点 %d）" % int(p["node"]))
	var seen := {}
	for p in ga["placed"] + gb["placed"]:
		seen[int(p["node"])] = true
	t.eq(seen.size(), 3, "两组不落同一点")
	t.eq(g.to_dict(), before, "原图一字不动")
	t.eq(_why(rep, 1), "group", "组放的点标 group，不算普通布点")


static func run_preset(t: TestCase) -> void:
	t.begin("MOD-288 · 预写事件占名额：图上已有 ev_a（上限 1）→ 普通布点不再给 ev_a，剩余 0；预写的组事件（ga 已有 1 个）不扣组的名额 —— 照原再放 1 个，合计超出（记 over）")
	var g := _g(["event", "event", "event", "event"])
	g.get_node(0).content["event"] = "ev_a"
	g.get_node(1).content["event"] = "g_a"
	g.get_node(1).content["event_group"] = "ga"
	var r := _rules({"ga": {"max_per_map": 1, "events": {"g_a": 1.0}}})
	var o := _orig(g, r)
	var rep := Mod288Quota.report(g, r)
	t.check(bool(rep["ok"]), "对账无差：%s" % str(rep["diff"]))
	t.eq([rep["events"], int(rep["count"])], [o[0], o[2]], "同原")
	t.eq([(rep["preset"] as Array).size(), _why(rep, 0), _why(rep, 1)], [2, "preset", "preset"], "预设两点分开记")
	t.eq([String(rep["events"][0]), String(rep["events"][1])], ["ev_a", "g_a"], "预设不被覆盖")
	var ca := _cap(rep, "ev_a")
	t.eq([int(ca["preset"]), int(ca["normal"]), int(ca["after"]), int(ca["left"]), bool(ca["over"])], [1, 0, 1, 0, false], "ev_a：预设占 1，普通不再给")
	var ga := _row(rep, "ga")
	t.eq([int(ga["existing"]), (ga["placed"] as Array).size(), int(ga["total"]), bool(ga["over"])], [1, 1, 2, true], "组：已有 1 + 新放 1 > 上限 1（照原，记下）")


static func run_all_capped(t: TestCase) -> void:
	t.begin("MOD-288 · 普通表全部超额：4 个事件点、表里 ev_a / ev_b 各限 1 —— 2 个配上，2 个 capped_all（转场）；没表的类型 no_table；随机点 random")
	var g := _g(["event", "event", "event", "event", "rest", "random"])
	var r := _rules()
	var o := _orig(g, r)
	var rep := Mod288Quota.report(g, r)
	t.check(bool(rep["ok"]), "对账无差")
	t.eq([int(rep["count"]), rep["events"]], [o[2], o[0]], "同原")
	var whys := []
	for id in 6:
		whys.append(_why(rep, id))
	t.eq(whys.count("filled"), 2, "配上 2 个")
	t.eq(whys.count("capped_all"), 2, "2 个全满不配")
	t.eq([whys[4], whys[5]], ["no_table", "random"], "没表 / 随机点")
	t.eq([int(_cap(rep, "ev_a")["left"]), int(_cap(rep, "ev_b")["left"]), bool(_cap(rep, "ev_a")["over"])], [0, 0, false], "两样都用满、不超")


static func run_short(t: TestCase) -> void:
	t.begin("MOD-288 · 候选不足与没掷中：组要 3 个、只有 1 个事件点 → 放 1 差 2；chance 0 → 整组不放（chance），原也不放")
	var g := _g(["battle", "event", "search"])
	var r := _rules({"ga": {"max_per_map": 3, "events": {"g_a": 1.0}}, "gz": {"max_per_map": 1, "chance": 0.0, "events": {"g_z": 1.0}}})
	var o := _orig(g, r)
	var rep := Mod288Quota.report(g, r)
	t.check(bool(rep["ok"]), "对账无差")
	t.eq([rep["events"], int(rep["count"])], [o[0], o[2]], "同原")
	var ga := _row(rep, "ga")
	t.eq([int(ga["pool"]), (ga["placed"] as Array).size(), int(ga["short"]), String(ga["stop"])], [1, 1, 2, "pool_empty"], "差 2")
	var gz := _row(rep, "gz")
	t.eq([String(gz["stop"]), (gz["placed"] as Array).size()], ["chance", 0], "没掷中")
	t.check(float(gz["roll"]) >= float(gz["chance"]), "掷数 ≥ 概率")
	t.eq(String(rep["events"][2]), "ev_s", "搜索点照普通表")
	var empty := _rules({"ge": {"max_per_map": 1, "events": {}}})
	var re := Mod288Quota.report(_g(["event"]), empty)
	t.eq([String(_row(re, "ge")["stop"]), bool(re["ok"])], ["no_event", true], "组表为空：no_event，同原（选中的点留给普通表）")


static func run_reveal(t: TestCase) -> void:
	t.begin("MOD-288 · 随机点后来揭开：铺完后 ev_a / ev_b 已满 → 揭成事件点配不上（capped 两样、pick 空）；放开一样 → 给的与原 pick_for 一致；已有事件的点 kept；原图不动")
	var g := _g(["event", "event", "random"])
	var r := _rules()
	EventPlacer.fill(g, r)
	var before := g.to_dict()
	var rv := Mod288Quota.reveal(g, 2, &"event", r)
	t.eq([bool(rv["ok"]), String(rv["pick"]), rv["capped"], rv["open"]], [true, "", ["ev_a", "ev_b"], []], "全满：配不上")
	var r2 := _rules({}, {"ev_a": 1})
	var rv2 := Mod288Quota.reveal(g, 2, &"event", r2)
	t.eq([String(rv2["pick"]), rv2["open"]], [String(EventPlacer.pick_for(g.get_node(2), &"event", r2, g)), ["ev_b"]], "放开 ev_b：同原 pick_for")
	t.eq(String(rv2["pick"]), "ev_b", "只剩 ev_b")
	var rv3 := Mod288Quota.reveal(g, 0, &"event", r)
	t.eq([String(rv3["why"]), String(rv3["would"])], ["kept", String(g.get_node(0).content["event"])], "已有的不换")
	t.eq(g.to_dict(), before, "原图不动")
	t.eq(Mod288Quota.reveal(g, 99, &"event", r)["why"], "no_node", "没这个点")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-288 · 旧档补查：存档图里有的点没 event 键 —— 补查给出原 pick_for 踩上去会配的，不铺组、不重排、不写；读档后与原图事件键一致")
	var g := _g(["event", "event", "search", "event"])
	var r := _rules({"ga": {"max_per_map": 1, "events": {"g_a": 1.0}}}, {})
	EventPlacer.fill(g, r)
	var d := g.to_dict()
	var old := MapGraph.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.eq(Mod288Quota._events(old), Mod288Quota._events(g), "存读后事件键同")
	t.eq(Mod288Quota._groups_of(old), Mod288Quota._groups_of(g), "存读后组名同")
	for id in [2, 3]:
		old.get_node(id).content.erase("event")
	var before := old.to_dict()
	var rc := Mod288Quota.recheck(old, r)
	t.eq([bool(rc["ok"]), (rc["rows"] as Array).size(), int(rc["groups_placed"])], [true, 2, 0], "两点要补，组不动")
	for row in rc["rows"]:
		t.eq(String(row["would"]), String(EventPlacer.pick_for(old.get_node(int(row["node"])), StringName(row["type"]), r, old)), "点 %d 同原 pick_for" % int(row["node"]))
	t.eq(old.to_dict(), before, "补查不写")


static func run_again(t: TestCase) -> void:
	t.begin("MOD-288 · 二次调用：铺满的图再跑原 fill —— 一个不加、不覆盖；留着空点（全满转场）的图再跑：组照原又放进空点，记 added + group_over，已有的不覆盖；原图不动")
	var g := _g(["event", "event"])
	var r := _rules()
	EventPlacer.fill(g, r)
	var a1 := Mod288Quota.again(g, r)
	t.eq([bool(a1["ok"]), a1["added"], a1["overwrote"], a1["group_over"], int(a1["count"])], [true, [], [], [], 0], "铺满：无差")
	var g2 := _g(["event", "event", "event", "event"])
	var rg := _rules({"ga": {"max_per_map": 1, "events": {"g_a": 1.0}}})
	EventPlacer.fill(g2, rg)
	var before := g2.to_dict()
	var empty := 4 - Mod288Quota._events(g2).size()
	t.check(empty > 0, "第一次铺完还空 %d 个点（ev_a / ev_b 用满）" % empty)
	var a2 := Mod288Quota.again(g2, rg)
	t.eq([(a2["added"] as Array).size(), a2["overwrote"]], [1, []], "二次：组又放 1 个，不覆盖")
	t.eq([String(a2["added"][0]["group"]), a2["group_over"]], ["ga", [{"group": "ga", "have": 2, "want": 1}]], "记组超出")
	t.eq(g2.to_dict(), before, "原图不动")


## 真实开局图：去掉事件键与组名后重铺，与原 fill 在副本上的事件键、分组、返回数一致；与开局时原图的事件键也一致（生成后没别处改）
static func run_real(t: TestCase) -> void:
	t.begin("MOD-288 · 真实开局图（自由模式种子 4 / 11 / 14）：清掉事件后重铺，与原 fill 一致；与开局原图的事件键一致；全图限额不超")
	var c = NodeScreens._content()
	for s in [4, 11, 14]:
		var f := Support.flow(c, "288_%d" % s)
		var run := f.begin(c.chapter, NodeScreens._kit(c), s)
		if run == null:
			t.check(false, "种子 %d 开局" % s)
			continue
		var bare := MapGraph.from_dict(run.map.to_dict())
		for id in bare.node_ids():
			bare.get_node(id).content.erase("event")
			bare.get_node(id).content.erase("event_group")
		var o := _orig(bare, run.node_rules)
		var rep := Mod288Quota.report(bare, run.node_rules)
		t.check(bool(rep["ok"]), "种子 %d 对账无差：%s" % [s, str(rep["diff"])])
		t.eq([rep["events"], int(rep["count"])], [o[0], o[2]], "种子 %d 同原 fill" % s)
		var live := Mod288Quota._events(run.map)
		var same := 0
		for id in live:
			if String(rep["events"].get(id, "")) == String(live[id]):
				same += 1
		t.eq(same, live.size(), "种子 %d 开局原图 %d 处事件逐点相同" % [s, live.size()])
		for row in rep["caps"]:
			t.check(not bool(row["over"]), "种子 %d %s 不超（%d / %d）" % [s, row["event"], int(row["after"]), int(row["cap"])])
