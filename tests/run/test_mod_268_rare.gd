extends RefCounted
## MOD-268：稀有资源点名额与分环保留。魔法废墟原图（中图）同种子与原版 RareNodes.roll 逐点核对；
## 档位边界、零与满概率、名额超出候选、同环多点、缺环号、多个种类（替身规则在内存副本上加一种）；
## 已开局的图只读现状不重掷；没留的点只去 search_kind；地图与全局随机不动；两轮存读一致。

const K := preload("res://core/run/mod_268/mod268_keys.gd")
const M := preload("res://core/run/mod_268/mod268_rare.gd")


static func _ctx() -> Array:
	var c := TestSupport.load_content("free_mode")
	var rules := (ContentPaths.load_asset("node_rules", String(c.chapter.node_rules)) as NodeRules).with_chapter_events(c.chapter.chapter_events)
	return [c, rules]


static func _map(c: TestSupport.Content, s: int) -> MapGraph:
	return c.chapter.map_source.resolve(s, &"medium")


static func _copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


## 规则副本：[param kind] 的稀有表换成 [param table]
static func _rules_with(rules: NodeRules, kind: String, table: Array) -> NodeRules:
	var r := rules.duplicate(true) as NodeRules
	var kinds := rules.search_kinds.duplicate(true)
	(kinds[kind] as Dictionary)["rare"] = table
	r.search_kinds = kinds
	return r


## 原版在副本上掷：留下的点（排序）
static func _orig(g: MapGraph, rules: NodeRules, level: int, s: int, kind: String) -> Array:
	var m := _copy(g)
	RareNodes.roll(m, rules, level, s)
	return M._settled(m, kind)["kept"]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-268 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 0.5}) == {"on": false, "why": "bad_value"}, "小数：只停这一项")


static func run_tiers(t: TestCase) -> void:
	t.begin("MOD-268 · 档位边界")
	var rules: NodeRules = _ctx()[1]
	var rk: Dictionary = rules.search_kinds["runes"]
	var got := []
	for lv in [-1, 0, 3, 4, 7, 8, 12]:
		var tier := RareNodes.tier_of(rk, lv)
		got.append([lv, int(tier.get("slots", 0)), float(tier.get("chance", 0.0))])
	t.check(got == [[-1, 0, 0.0], [0, 1, 0.4], [3, 1, 0.4], [4, 2, 0.5], [7, 2, 0.5], [8, 3, 0.6], [12, 3, 0.6]], "边界：%s" % [got])


static func run_match(t: TestCase) -> void:
	t.begin("MOD-268 · 同种子与原版逐点一致（8 个种子 × 三档）；不动原图与全局随机")
	var x := _ctx()
	var c: TestSupport.Content = x[0]
	var rules: NodeRules = x[1]
	var bad := 0
	var n := 0
	var seen_hit := false
	for s in range(1, 9):
		var g := _map(c, s)
		if g == null:
			continue
		var dump := JSON.stringify(g.to_dict())
		seed(2681)
		var want := randi()
		seed(2681)
		for lv in [0, 4, 8]:
			var v := M.view(g, rules, lv, s)
			var plan: Dictionary = v["kinds"]["runes"]
			var mine: Array = plan["kept"].duplicate()
			mine.sort()
			n += 1
			if mine != _orig(g, rules, lv, s, "runes"):
				bad += 1
			if int(plan["hits"]) > 0:
				seen_hit = true
			var fates := {}
			for r in plan["rows"]:
				fates[r["fate"]] = true
		t.check(randi() == want, "种子 %d：全局随机没被碰" % s)
		t.check(JSON.stringify(g.to_dict()) == dump, "种子 %d：原图不动" % s)
	t.check(n >= 16 and bad == 0, "%d 组逐点一致（不一致 %d）" % [n, bad])
	t.check(seen_hit, "至少有一组掷中")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-268 · 零 / 满概率、名额超出候选、同环多点、缺环号")
	var x := _ctx()
	var c: TestSupport.Content = x[0]
	var rules: NodeRules = x[1]
	var g := _map(c, 3)
	var zero := _rules_with(rules, "runes", [{"from_level": 0, "slots": 5, "chance": 0.0}])
	var full := _rules_with(rules, "runes", [{"from_level": 0, "slots": 50, "chance": 1.0}])
	var vz: Dictionary = M.view(g, zero, 0, 3)["kinds"]["runes"]
	t.check(vz["hits"] == 0 and (vz["kept"] as Array).is_empty() and (vz["rows"] as Array).all(func(r: Dictionary) -> bool: return r["fate"] == "drop_quota"), "零概率：一个不留，全是名额已满")
	t.check(_orig(g, zero, 0, 3, "runes").is_empty(), "原版也一个不留")
	var vf: Dictionary = M.view(g, full, 0, 3)["kinds"]["runes"]
	var rings := {}
	for r in vf["rows"]:
		rings[r["ring"]] = true
	t.check(vf["hits"] == 50 and (vf["kept"] as Array).size() == rings.size() and int(vf["candidates"]) >= rings.size(), "满概率、名额超出候选：每环留一个（%d 环 / %d 候选）" % [rings.size(), vf["candidates"]])
	var kf: Array = vf["kept"].duplicate()
	kf.sort()
	t.check(kf == _orig(g, full, 0, 3, "runes"), "与原版一致")
	var same := _copy(g)
	var nr := 0
	for id in same.node_ids():
		if String(same.get_node(id).content.get("search_kind", "")) == "runes":
			same.get_node(id).layout["ring"] = 1
			nr += 1
	var vs: Dictionary = M.view(same, full, 0, 3)["kinds"]["runes"]
	t.check(nr >= 2 and (vs["kept"] as Array).size() == 1 and (vs["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["fate"] == "drop_ring").size() == nr - 1, "同环多点（%d 点挤在一环）：只留一个，其余同环已留" % nr)
	var ks: Array = vs["kept"].duplicate()
	t.check(ks == _orig(same, full, 0, 3, "runes"), "与原版一致")
	var miss := _copy(g)
	for id in miss.node_ids():
		if String(miss.get_node(id).content.get("search_kind", "")) == "runes":
			miss.get_node(id).layout.erase("ring")
	var vm: Dictionary = M.view(miss, full, 0, 3)["kinds"]["runes"]
	t.check((vm["rows"] as Array).all(func(r: Dictionary) -> bool: return r["ring_missing"] and String(r["ring"]).begins_with("id")) and (vm["kept"] as Array).size() == nr, "缺环号：每点自成一环，满概率全留")
	var km: Array = vm["kept"].duplicate()
	km.sort()
	t.check(km == _orig(miss, full, 0, 3, "runes"), "与原版一致")


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-268 · 多个种类：替身规则给矿脉也加稀有表，各用各的随机")
	var x := _ctx()
	var c: TestSupport.Content = x[0]
	var rules: NodeRules = x[1]
	var two := _rules_with(rules, "mine", [{"from_level": 0, "slots": 1, "chance": 1.0}])
	t.check(RareNodes.rare_kinds(two) == (["mine", "runes"] as Array[String]), "两种稀有类")
	var bad := 0
	for s in range(1, 6):
		var g := _map(c, s)
		var v: Dictionary = M.view(g, two, 4, s)["kinds"]
		var m := _copy(g)
		RareNodes.roll(m, two, 4, s)
		for kind in ["mine", "runes"]:
			var k: Array = (v[kind]["kept"] as Array).duplicate()
			k.sort()
			if k != M._settled(m, kind)["kept"]:
				bad += 1
		var runes_alone: Array = (M.view(g, rules, 4, s)["kinds"]["runes"]["kept"] as Array).duplicate()
		var runes_two: Array = (v["runes"]["kept"] as Array).duplicate()
		if runes_alone != runes_two:
			bad += 1
	t.check(bad == 0, "5 个种子：两种都与原版一致，加一种不改符文堆的结果")


static func run_settled(t: TestCase) -> void:
	t.begin("MOD-268 · 已开局的图：只读现状不重掷；没留的点只去 search_kind；两轮存读；开关")
	var x := _ctx()
	var c: TestSupport.Content = x[0]
	var rules: NodeRules = x[1]
	var raw := _map(c, 5)
	var plan: Dictionary = M.view(raw, rules, 8, 5)["kinds"]["runes"]
	var rolled := _copy(raw)
	RareNodes.roll(rolled, rules, 8, 5)
	var sv := M.view(rolled, rules, 8, 5, true)
	var k: Array = plan["kept"].duplicate()
	k.sort()
	t.check(sv["mode"] == "settled" and sv["kinds"]["runes"]["kept"] == k, "已开局：读现状 = 预演的保留点（%s）" % [k])
	var other := 0
	for id in raw.node_ids():
		var a := raw.get_node(id)
		var b := rolled.get_node(id)
		var ca := a.content.duplicate(true)
		if String(ca.get("search_kind", "")) == "runes" and not k.has(id):
			ca.erase("search_kind")
		if ca != b.content or a.layout != b.layout or a.type != b.type:
			other += 1
	t.check(other == 0, "没留的点只去 search_kind，别的都不动")
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(_copy(rolled).to_dict())))
	var sv2 := M.view(back, rules, 8, 5, true)
	t.check(sv2["kinds"] == sv["kinds"], "两轮存读：保留点一样，不重掷")
	var rb := MapGraph.from_dict(JSON.parse_string(JSON.stringify(raw.to_dict())))
	var p2: Dictionary = M.view(rb, rules, 8, 5)["kinds"]["runes"]
	t.check(p2["kept"] == plan["kept"] and p2["draws"] == plan["draws"], "原图存读后预演一样")
	t.check(M.view(raw, rules, 8, 5, false, {K.KEY: false}) == {"on": false, "why": "set"} and M.view(raw, rules, 8, 5, false, {K.KEY: "x"}) == {"on": false, "why": "bad_value"}, "关 / 坏值：只给开关结果")
