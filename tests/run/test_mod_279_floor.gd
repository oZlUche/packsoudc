## MOD-279 搜索保底档位与实际抽取（[Mod279Config] [Mod279Draw] [Mod279Run]）：真实物品库、真实 standard 节点规则的搜索表，原 SearchSession.draw_items；
## 同种子逐件核对保底数超过原抽数、上限压低保底、指定种类为空、无合格高档、空池与额外物；含原末尾混洗，比抽完后的下一随机值；
## 预演不推进真实会话，保底不算额外赠送；揭示前不给玩家保底顺序。
extends RefCounted


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _rules() -> SearchRules:
	var nr: NodeRules = load(ContentPaths.asset_file("node_rules", "standard"))
	return nr.search


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _floor(v: Array) -> Array[int]:
	var out: Array[int] = []
	for x in v:
		out.append(int(x))
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-279 · 开关：缺省开，关 / 非布尔只停解释（结果照原入口、仍不推进），未知键留着，存读")
	t.eq(Mod279Config.from({}).why(), "", "缺省开")
	t.eq(Mod279Config.from({"search.floor_detail": false}).why(), "off", "关")
	t.eq(Mod279Config.from({"search.floor_detail": 2}).why(), "invalid", "非布尔")
	t.eq(Mod279Config.from({"search.floor_detail": true, "k": 0}).unknown, {"k": 0}, "未知键留着")
	t.eq(Mod279Run.restore(Mod279Run.save(Mod279Config.from({"search.floor_detail": false}))).why(), "off", "存读")
	var db := _items()
	var r := _rng(3)
	var st := r.state
	var res := Mod279Draw.explain(_rules(), db, 0.5, 0, r, -1, _floor([1]), {}, [], 0.0, [] as Array[StringName], Mod279Config.from({"search.floor_detail": false}))
	t.eq([String(res["why"]), (res["rows"] as Array).size(), r.state == st], ["plain:off", 0, true], "关：只给结果、不推进")


static func run_many_seeds(t: TestCase) -> void:
	t.begin("MOD-279 · 同种子逐件一致：200 个种子 × 深度 / 危险 / 保底表，重走 = 原 draw_items（含末尾混洗），抽完后的下一随机值相同；真实随机数一步不动；对账无差")
	var db := _items()
	var rules := _rules()
	var bad := 0
	var moved := 0
	var floors := [[], [1], [2, 0], [3, 1, 1], [4]]
	for s in 200:
		var f := _floor(floors[s % floors.size()])
		var r := _rng(s)
		var st := r.state
		var res := Mod279Draw.explain(rules, db, float(s % 10) / 10.0, s % 3, r, -1, f)
		if r.state != st:
			moved += 1
		if not bool(res["ok"]) or not Mod279Draw.check(res).is_empty():
			bad += 1
	t.eq([bad, moved], [0, 0], "200 次：无差、不推进")


static func run_floor_over_roll(t: TestCase) -> void:
	t.begin("MOD-279 · 保底数超过原抽数：原抽 1-2 件、保底 5 位 —— 件数 = 5，全是保底位、自由位 0（保底补足不是额外赠送）；每位稀有度 ≥ 下限")
	var db := _items()
	var res := Mod279Draw.explain(_rules(), db, 0.3, 0, _rng(11), -1, _floor([2, 2, 1, 1, 0]))
	t.check(int(res["n_roll"]) < 5, "原抽数 %d" % int(res["n_roll"]))
	t.eq([(res["out"] as Array).size(), int(res["free"]), (res["extra_ids"] as Array).size()], [5, 0, 0], "5 件，自由 0，额外 0")
	var ok := 0
	for row in res["rows"]:
		if int(row["rarity"]) >= int(row["want"]):
			ok += 1
	t.eq(ok, 5, "每位都够下限")
	t.eq(bool(res["same"]), true, "与原入口一致")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-279 · 上限压低保底：上限 1、保底 [4, 3] —— 两位都压到 1（capped），抽中的不超过 1；候选里没有 2 档以上")
	var db := _items()
	var res := Mod279Draw.explain(_rules(), db, 0.5, 1, _rng(7), 1, _floor([4, 3]))
	var rows: Array = res["rows"]
	t.eq([int(rows[0]["at"]), bool(rows[0]["capped"]), int(rows[1]["at"])], [1, true, 1], "压到 1")
	var top := 0
	for id in res["out"]:
		top = maxi(top, db.get_def(StringName(String(id))).rarity)
	t.check(top <= 1, "最高 %d" % top)
	t.eq(bool(res["same"]), true, "与原入口一致")


static func run_relax(t: TestCase) -> void:
	t.begin("MOD-279 · 无合格高档：保底要 5 档（候选里没有）—— 逐级放宽到候选里有的最高档；放宽只往下")
	var db := _items()
	var cands := SearchSession.candidates(_rules(), db)
	var top := 0
	for id in cands:
		top = maxi(top, db.get_def(id).rarity)
	var res := Mod279Draw.explain(_rules(), db, 1.0, 2, _rng(5), -1, _floor([5]))
	var row: Dictionary = res["rows"][0]
	t.check(top < 5, "候选最高 %d" % top)
	t.eq([int(row["relaxed_to"]), int(row["rarity"]) >= int(row["relaxed_to"])], [top, true], "放宽到 %d" % top)
	t.eq(Mod279Draw.check(res), [] as Array[String], "对账无差")


static func run_kind(t: TestCase) -> void:
	t.begin("MOD-279 · 指定种类：材料点（mineral，矿点那一类）—— 保底位与自由位记从哪个池；种类为空（不存在的标签）—— 全走全池，与原入口一致；分池比例掷数也对得上")
	var db := _items()
	var res := Mod279Draw.explain(_rules(), db, 0.5, 0, _rng(21), -1, _floor([1, 0]), {}, ["mineral"], 0.3)
	t.check(int(res["kind"]) > 0, "矿类候选 %d" % int(res["kind"]))
	t.eq(bool(res["same"]), true, "与原入口一致")
	var pools := {}
	for s in 40:
		var r2 := Mod279Draw.explain(_rules(), db, 0.5, 0, _rng(s), -1, _floor([1, 0]), {}, ["mineral"], 0.5)
		for row in r2["rows"]:
			pools[String(row["pool"])] = true
		if not bool(r2["same"]):
			t.check(false, "种子 %d 不一致" % s)
	t.eq(pools.has("kind") and pools.has("all"), true, "两个池都出现过")
	var none := Mod279Draw.explain(_rules(), db, 0.5, 0, _rng(21), -1, _floor([1]), {}, ["no_such_tag"], 0.3)
	t.eq([int(none["kind"]), String(none["rows"][0]["pool"]), bool(none["same"])], [0, "all", true], "种类为空：全池、一致")


static func run_weights(t: TestCase) -> void:
	t.begin("MOD-279 · 按档与档内：每位记合格候选各档权重合计（按档），抽中那件在档内的份额（档内）；产物权重只改档内份额、不改档合计")
	var db := _items()
	var plain := Mod279Draw.explain(_rules(), db, 0.4, 0, _rng(9), -1, _floor([1]))
	var prod := Mod279Draw.explain(_rules(), db, 0.4, 0, _rng(9), -1, _floor([1]), {"mineral": 5.0})
	var a: Dictionary = plain["rows"][0]["tiers"]
	var b: Dictionary = prod["rows"][0]["tiers"]
	var same := 0
	for k in a:
		if absf(float(a[k]) - float(b.get(k, -1.0))) < 0.0001:
			same += 1
	t.eq(same, a.size(), "档合计相同（%d 档）" % a.size())
	t.check(float(plain["rows"][0]["share"]) > 0.0 and float(plain["rows"][0]["share"]) <= 1.0, "档内份额在 (0, 1]")
	t.eq([bool(plain["same"]), bool(prod["same"])], [true, true], "都与原入口一致")


static func run_empty_and_extra(t: TestCase) -> void:
	t.begin("MOD-279 · 空池：物品库空 —— 一件不出、下一随机值同原入口；额外物：放行一个包（规则不出包）—— 进候选、记在 extra_ids，与原入口一致")
	var res := Mod279Draw.explain(_rules(), ItemDatabase.new(), 0.5, 0, _rng(4), -1, _floor([1, 1]))
	t.eq([String(res["why"]), (res["out"] as Array).size(), bool(res["same"])], ["empty_pool", 0, true], "空池")
	t.eq(String(Mod279Draw.explain(null, _items(), 0.5, 0, _rng(4))["why"]), "no_rules", "没规则")
	var db := _items()
	var bag: StringName = &""
	for id in db.all_ids():
		var d := db.get_def(id)
		if d != null and d.is_bag and not d.is_bullion():
			bag = id
			break
	t.check(bag != &"", "有包")
	var extra: Array[StringName] = [bag]
	var r2 := Mod279Draw.explain(_rules(), db, 0.5, 0, _rng(4), -1, _floor([0]), {}, [], 0.0, extra)
	t.eq([r2["extra_ids"], bool(r2["same"])], [[String(bag)], true], "额外物 %s 进候选" % String(bag))


static func run_shuffle(t: TestCase) -> void:
	t.begin("MOD-279 · 末尾混洗：有保底才洗；pre_shuffle 是抽的次序，out 是洗过的，同一组件；没保底不洗（out = 抽的次序）")
	var db := _items()
	var res := Mod279Draw.explain(_rules(), db, 0.6, 1, _rng(17), -1, _floor([2, 1, 0, 0]))
	var a: Array = (res["pre_shuffle"] as Array).duplicate()
	var b: Array = (res["out"] as Array).duplicate()
	a.sort()
	b.sort()
	t.eq(a, b, "同一组件")
	var order: Array = []
	for row in res["rows"]:
		order.append(StringName(String(row["pick"])))
	t.eq(res["pre_shuffle"], order, "pre_shuffle = 逐位抽中的次序")
	var none := Mod279Draw.explain(_rules(), db, 0.6, 1, _rng(17))
	t.eq(none["pre_shuffle"], none["out"], "没保底不洗")


static func run_player(t: TestCase) -> void:
	t.begin("MOD-279 · 给玩家：揭示前空；揭示后只给件数与保底说明，不给哪件是保底")
	var db := _items()
	var f := _floor([2, 0])
	var res := Mod279Draw.explain(_rules(), db, 0.6, 1, _rng(17), -1, f)
	t.eq(Mod279Draw.for_player(res, false, f), {}, "揭示前：空")
	var shown := Mod279Draw.for_player(res, true, f)
	t.eq([shown.keys().size(), int(shown["count"]), String(shown["floor"]) == SearchSession.floor_text(f)], [2, (res["out"] as Array).size(), true], "揭示后：件数 + 说明")


static func run_real_session(t: TestCase) -> void:
	t.begin("MOD-279 · 真实一局的搜索点：本局规则、节点深度 / 危险 / 产物与 floor_for 的保底；预演 = 之后真搜出来的那几件（同一会话随机数），预演不推进")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"search" and not n.content.has("only_tags"):
			node = n
			break
	t.check(node != null, "有搜索点")
	if node == null:
		return
	var f := SearchSession.floor_for(node, run.node_rules.search, run.difficulty)
	var r := _rng(node.content_seed)
	var depth := 0.5
	var res := Mod279Draw.explain(run.node_rules.search, c.items, depth, node.danger, r, -1, f)
	var real := SearchSession.draw_items(run.node_rules.search, c.items, depth, node.danger, r, -1, f)
	t.eq(res["out"], Array(real), "预演 = 真抽（保底 %s）" % str(f))
