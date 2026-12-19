## MOD-404：献祭规则逐条命中、未取整值与合计（自造规则与物品；另把仓内全部神 × 全部物品对一遍）。不扣件、不入账
extends RefCounted

const X := preload("res://core/run/mod_404/mod404_offer.gd")


static func _def(bits: String, rarity: int, tags: Array = [], stats: Dictionary = {}) -> ItemDef:
	var d := ItemDef.new()
	d.id = &"mod404_probe"
	d.shape = ItemShape.from_bits(bits)
	d.rarity = rarity
	var ts: Array[StringName] = []
	for t in tags:
		ts.append(StringName(t))
	d.tags = ts
	if not stats.is_empty():
		d.combat = CombatProfile.new()
		d.combat.base_stats = stats
	return d


static func _rule(tags: Array = [], mult: float = 1.0, per_cell: bool = false, min_cells: int = 0, grade: int = -1, stat: StringName = &"") -> OfferingRule:
	var r := OfferingRule.new()
	var ts: Array[StringName] = []
	for t in tags:
		ts.append(StringName(t))
	r.tags = ts
	r.multiplier = mult
	r.per_cell = per_cell
	r.min_cells = min_cells
	r.exact_grade = grade
	r.has_stat = stat
	return r


static func _faith(rules: Array, fid: StringName = &"mod404_god") -> FaithDef:
	var f := FaithDef.new()
	f.id = fid
	var rs: Array[OfferingRule] = []
	for r in rules:
		rs.append(r)
	f.offerings = rs
	return f


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原报价照算；未知键留；存读回")
	var f := _faith([_rule(["weapon"], 5.0)])
	var d := _def("1", 1, ["weapon"])
	t.eq(String(X.look(f, d)["why"]), "", "缺省开")
	var off := X.look(f, d, {"altar.offer_rules_detail": false})
	t.check(off["why"] == "off" and int(off["host"]) == 10 and not off.has("rows"), "关：原报价 10 照出")
	t.eq(String(X.look(f, d, {"altar.offer_rules_detail": "on"})["why"]), "invalid", "非布尔")
	var c := Mod404Config.from({"altar.offer_rules_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod404Run.restore(JSON.parse_string(JSON.stringify(Mod404Run.save(c)))).why(), "off", "存读回")


static func run_tags_volume(t: TestCase) -> void:
	t.begin("多标签任一命中叠加体积：标签和格数、体积档是「且」；列出命中的是哪几个标签")
	var r := _rule(["armor", "shield"], 5.0, false, 9)
	var big := _def("111\n111\n111", 2, ["shield", "armor"])
	var row := X.rule_row(r, big)
	t.check(bool(row["matched"]) and row["hit"] == ["armor", "shield"], "两个标签都中、9 格：命中，列 armor、shield")
	t.eq(int(row["rounded"]), 20, "2^2 × 5 = 20（标签中两个不加倍）")
	var small := _def("11\n11", 2, ["shield"])
	var r2 := X.rule_row(r, small)
	t.check(not bool(r2["matched"]) and r2["failed"] == ["min_cells"] and int(r2["host_value"]) == 0, "4 格：只差格数，不计分")
	var none := X.rule_row(r, _def("111\n111\n111", 2, ["weapon"]))
	t.check(none["failed"] == ["tags"] and not bool(none["host_match"]), "9 格但标签不中")
	var g := _rule([], 5.0, false, 0, 2)
	for bits in ["1111", "11111", "11111111", "111111111"]:
		var dd := _def(bits, 0)
		var rr := X.rule_row(g, dd)
		t.eq(bool(rr["matched"]), bool(rr["host_match"]), "恰好中档：%d 格（档 %d）与原一致" % [int(rr["cells"]), int(rr["grade"])])
	t.check(bool(X.rule_row(g, _def("11111", 0))["matched"]) and not bool(X.rule_row(g, _def("1111", 0))["matched"]) and not bool(X.rule_row(g, _def("111111111", 0))["matched"]), "5～8 格算中档，4 和 9 不算")


static func run_stat(t: TestCase) -> void:
	t.begin("显式属性与默认值：写了就算（哪怕写的是 0），没写不算；名字键是 StringName 时")
	var r := _rule([], 8.0, false, 0, -1, &"crit_chance")
	t.check(bool(X.rule_row(r, _def("1", 1, [], {"crit_chance": 0.15}))["host_match"]), "写了 0.15：算")
	t.check(bool(X.rule_row(r, _def("1", 1, [], {"crit_chance": 0.0}))["host_match"]), "写了 0：也算（显式即带有）")
	t.check(not bool(X.rule_row(r, _def("1", 1, [], {"damage": 3}))["host_match"]), "只写了别的：不算（默认 10% 暴击不算带有）")
	t.check(not bool(X.rule_row(r, _def("1", 1))["host_match"]), "没有战斗面：不算")
	var sn := X.rule_row(r, _def("1", 1, [], {&"crit_chance": 0.2}))
	t.eq(bool(sn["matched"]), bool(sn["host_match"]), "键写成 StringName：独立与原一致（%s）" % str(sn["host_match"]))


static func run_commission(t: TestCase) -> void:
	t.begin("委托物排除：不管标签、格数命中与否都不计分；空规则（什么都不看）也排除")
	var d := _def("1", 3, ["weapon", "commission"])
	var row := X.rule_row(_rule(["weapon"], 5.0), d)
	t.check(not bool(row["matched"]) and row["failed"] == ["commission"] and int(row["host_value"]) == 0, "带委托标签：0")
	t.eq(int(X.rule_row(_rule(), d)["host_value"]), 0, "空规则也是 0")
	t.eq(int(X.rule_row(_rule(), _def("1", 3))["host_value"]), 8, "同一件不是委托物：空规则 2^3 = 8")
	t.eq(int(X.rule_row(_rule(), null)["host_value"]), 0, "没有定义：0")


static func run_rarity(t: TestCase) -> void:
	t.begin("负稀有度按 0；逐格倍率；半点边界（0.5 进 1、1.5 进 2、2.5 进 3）")
	t.eq(int(X.rule_row(_rule([], 5.0), _def("1", -3))["host_value"]), 5, "稀有度 -3 → 按 0：5")
	var pc := _rule([], 0.25, true)
	for pair in [["11", 0, 1], ["111111", 0, 2], ["1111111111", 0, 3], ["111", 1, 2]]:
		var dd := _def(String(pair[0]), int(pair[1]))
		var rr := X.rule_row(pc, dd)
		t.check(int(rr["rounded"]) == int(rr["host_value"]) and int(rr["host_value"]) == int(pair[2]), "%d 格、稀有 %d：未取整 %s → %d" % [int(rr["cells"]), int(pair[1]), str(rr["raw"]), int(rr["host_value"])])
	t.eq(int(X.rule_row(_rule([], 0.4), _def("1", 0))["host_value"]), 0, "0.4 → 0（命中了也是 0 分）")
	t.eq(int(X.rule_row(_rule([], -2.0), _def("1", 0))["host_value"]), 0, "负倍率 → 0")


static func run_multi(t: TestCase) -> void:
	t.begin("一件中多条：逐条取整再合计 vs 先合计再取整；失败的条件不另计分；自己神的赐福版翻倍")
	var f := _faith([_rule(["weapon"], 0.5), _rule(["crafted"], 0.5), _rule(["food"], 99.0)])
	var d := _def("1", 0, ["weapon", "crafted"])
	var r := X.item(f, d)
	t.check(bool(r["same"]), "与原一致：%s" % str(r["host"]))
	t.eq(int(r["matched"]), 2, "中两条，food 那条不中")
	t.eq(int(r["host"]), 2, "原：0.5 → 1、0.5 → 1，合计 2")
	t.eq(int(r["merged"]), 1, "先合计 1.0 再取整 = 1")
	t.eq(int(r["round_gap"]), 1, "差 1")
	var f2 := _faith([_rule(["weapon"], 5.0)], &"sun")
	var blessed := _def("1", 1, ["weapon", "faith:sun"])
	blessed.blessed_of = &"base_probe"
	var rb := X.item(f2, blessed)
	t.check(bool(rb["doubled"]) and int(rb["host"]) == 20 and bool(rb["same"]), "日神的赐福版献给日神：10 × 2 = 20")
	var other := X.item(_faith([_rule(["weapon"], 5.0)], &"brute"), blessed)
	t.check(not bool(other["doubled"]) and int(other["host"]) == 10, "献给别的神不翻倍")


static func run_real(t: TestCase) -> void:
	t.begin("仓内全部神 × 全部物品：独立计值与原 offering_value 逐件一致；列多条命中与取整差")
	var faiths: Array = FaithDef.load_all().values()
	var db := ItemDatabase.new()
	db.load_dir()
	var s := X.scan(faiths, db)
	t.check(int(s["pairs"]) > 1000, "对了 %d 对" % int(s["pairs"]))
	t.check((s["differ"] as Array).is_empty(), "不一致：%s" % str((s["differ"] as Array).slice(0, 5)))
	t.check((s["gaps"] as Array).is_empty(), "仓内倍率都是整数，逐条与合并取整没有差：%s" % str((s["gaps"] as Array).slice(0, 5)))
	t.check((s["multi"] as Array).size() > 0, "多条命中的有 %d 对" % (s["multi"] as Array).size())
	t.begin("交换规则次序：合计一样")
	for f in faiths:
		var fd := f as FaithDef
		if fd.offerings.size() < 2:
			continue
		var rev := fd.duplicate() as FaithDef
		var list: Array[OfferingRule] = fd.offerings.duplicate()
		list.reverse()
		rev.offerings = list
		var bad := 0
		for id in db.all_ids():
			if fd.offering_value(db.get_def(id)) != rev.offering_value(db.get_def(id)):
				bad += 1
		t.eq(bad, 0, "%s 倒序后逐件一样" % fd.id)
