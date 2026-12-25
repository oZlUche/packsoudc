extends RefCounted
## AFFIX-01 八条新词缀：各在成立与不成立时算一次（斜着不算）；数值按档；抽到的概率；加工能出能转、不跨品类；重量进负重；提示写差什么

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")


static func _give(inst: ItemInstance, id: StringName, src := "search") -> ItemInstance:
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": src, "slots": 1,
		"rolls": [{"id": String(id), "value": ItemAffixes.value_of(id, inst.def)}]}
	return inst


## 一块 10×8 的裸棋盘，[param rows] = [[道具, 位置, 词条]...]
static func board(db: ItemDatabase, rows: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(10, 8), 0, false)
	for row in rows:
		var inst := ItemInstance.create(db.get_def(row[0]))
		if row.size() > 2:
			_give(inst, row[2])
		assert(g.place(inst, row[1]))
	return g


static func item(g: GridInventory, id: StringName) -> ItemInstance:
	for inst: ItemInstance in g.items():
		if inst.def.id == id:
			return inst
	return null


static func _spec(g: GridInventory) -> CombatantSpec:
	return BattleCompiler.compile(g, CompileInput.new())


static func _stat(g: GridInventory, id: StringName, key: StringName) -> float:
	var uid := item(g, id).uid
	for it in _spec(g).items:
		if it.source_uid == uid:
			return StatMath.to_float(it.stats.total_of(key))
	return -1.0


static func _cost(g: GridInventory, id: StringName) -> float:
	var uid := item(g, id).uid
	for it in _spec(g).items:
		if it.source_uid == uid:
			var rule := AffixKinds.attack_rule(it.rules)
			return (rule.costs[AffixKinds.stamina_at(rule)] as ResourceCost).amount
	return -1.0


static func _near(t: TestCase, got: float, want: float, eps: float, msg: String) -> void:
	t.check(absf(got - want) < eps, "%s（%s，要 %s）" % [msg, got, want])


static func _row(g: GridInventory, id: StringName) -> Dictionary:
	return BuildTip.rows(item(g, id), g)[0]


static func run_tiers(t: TestCase) -> void:
	t.begin("AFFIX-01 · 各档数值、不出的档和进不了池的")
	var db := Bags._db()
	var r := ItemAffixes.rules()
	var want := {&"grip": [1, 2, 3, 4], &"abreast": [1, 1, 2, 2], &"physic": [8, 12, 16, 20], &"counter": [25, 50, 75, 100], &"seam": [10, 14, 18, 22],
		&"laden": [0, 4, 5, 6], &"bulky": [0, 2, 3, 3], &"thin": [0, 2, 3, 3]}
	t.eq(AffixKinds.ALL.size(), want.size(), "八条")
	for id in want:
		var row := AffixKinds.row_of(id, r)
		var stat := StringName(String((row["tiers"] as Dictionary).keys()[0]))
		t.eq([1, 2, 3, 4].map(func(k: int) -> int: return AffixKinds.tier_value(row, stat, k)), want[id], "%s 绿～金" % id)
		t.check(bool(row["complex"]), "%s 占复杂位" % id)
	var green: Array = ItemAffixes.candidates(db.get_def(&"scimitar"), db)["ok"]
	t.check(green.has(&"grip") and green.has(&"counter") and not green.has(&"laden"), "绿武器有联动、没有代价条")
	var blue: Array = ItemAffixes.candidates(db.get_def(&"bone_broadsword"), db)["ok"]
	t.check(blue.has(&"laden") and not blue.has(&"abreast") and not blue.has(&"physic"), "蓝武器有坠铁，没有盾和甲的")
	var cheap := db.get_def(&"bone_broadsword").duplicate(true) as ItemDef
	var rule := AffixKinds.attack_rule(cheap.combat.rules)
	(rule.costs[AffixKinds.stamina_at(rule)] as ResourceCost).amount = 1.0
	t.check(AffixKinds.problem(&"counter", AffixKinds.row_of(&"counter", r), cheap, &"damage") != "", "攻击只耗 1 点的不出配重")
	rule.costs.clear()
	t.check(AffixKinds.problem(&"laden", AffixKinds.row_of(&"laden", r), cheap, &"damage") != "", "攻击不耗耐力的不出坠铁")
	var rag := db.get_def(&"chain_mail").duplicate(true) as ItemDef
	rag.combat.base_stats["max_armor"] = 12
	t.check(AffixKinds.problem(&"thin", AffixKinds.row_of(&"thin", r), rag, &"max_armor") != "", "护甲不够扣的不出薄内衬")
	for id in (r["items"] as Dictionary):
		var d := db.get_def(StringName(String(id)))
		for s in 60:
			var got := ItemAffixes.roll(d, s, "search", db)
			if got.is_empty():
				continue
			if not ItemAffixes.problems(d, got, db).is_empty():
				t.check(false, "%s 种子 %d 不合规：%s" % [id, s, ItemAffixes.problems(d, got, db)])


static func run_odds(t: TestCase) -> void:
	t.begin("AFFIX-01 · 蓝武器第一条抽到配重约 11.36%（10 万次）")
	var db := Bags._db()
	var def := db.get_def(&"bone_broadsword")
	var cands: Array[StringName] = []
	cands.assign(ItemAffixes.candidates(def, db)["ok"])
	t.eq(cands.size(), 7, "固定、比例、贴边、留白、护手、配重、坠铁")
	var odds := AffixRefresh.odds(cands)
	_near(t, float(odds[&"counter"]), 0.25 * 10.0 / 22.0, 0.00001, "算出来的概率")
	var hit := 0
	var n := 100000
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for i in n:
		if AffixRefresh.draw(cands, rng.randi()) == &"counter":
			hit += 1
	t.check(absf(float(hit) / n - 0.1136) < 0.004, "抽到 %.2f%%" % (100.0 * hit / n))
	var with_edge: Array[StringName] = AffixFill.candidates(def, {"rolls": [{"id": "edge", "value": 2}]}, db)
	t.check(not with_edge.has(&"counter") and with_edge.has(&"flat"), "已有贴边就不再出配重")


static func run_linked(t: TestCase) -> void:
	t.begin("AFFIX-01 · 护手、并肩、药衬、配重：挨着成立，斜着、隔开、不参战都不算")
	var db := Bags._db()
	# 每行：[词条, 主件, 配件, 看哪项, 每档加多少（按主件稀有度）]
	for row in [[&"grip", &"bone_broadsword", &"round_shield", BattleStats.DAMAGE, 2.0], [&"abreast", &"steel_round_shield", &"round_shield", BattleStats.BLOCK, 1.0],
			[&"physic", &"chain_mail", &"bandage", BattleStats.MAX_ARMOR, 12.0]]:
		var id: StringName = row[0]
		var main := db.get_def(row[1])
		var size := main.shape.size_rotated(0)
		var plain := _stat(board(db, [[row[1], Vector2i.ZERO]]), row[1], row[3])
		var side := board(db, [[row[1], Vector2i.ZERO, id], [row[2], Vector2i(size.x, 0)]])
		var bare := _stat(board(db, [[row[1], Vector2i.ZERO], [row[2], Vector2i(size.x, 0)]]), row[1], row[3])
		_near(t, _stat(side, row[1], row[3]) - bare, row[4], 0.001, "%s 挨着：+%s" % [id, row[4]])
		t.eq(_row(side, row[1])["ok"], true, "%s 提示写成立" % id)
		var corner := board(db, [[row[1], Vector2i.ZERO, id], [row[2], size]])
		_near(t, _stat(corner, row[1], row[3]), plain, 0.001, "%s 斜着不算" % id)
		t.eq(_row(corner, row[1])["ok"], false, "%s 提示写没成立" % id)
		t.eq(String(_row(corner, row[1])["why"]), AffixKinds.need(id), "%s 写差什么" % id)
		item(side, row[2]).state[ItemInstance.BENCHED_KEY] = true
		_near(t, _stat(side, row[1], row[3]), plain, 0.001, "%s 挨着的不参战就不算" % id)
	var w := db.get_def(&"bone_broadsword").shape.size_rotated(0)
	var gear := board(db, [[&"bone_broadsword", Vector2i.ZERO, &"counter"], [&"brass_gear", Vector2i(w.x, 0)]])
	_near(t, _cost(gear, &"bone_broadsword"), 5.5, 0.001, "配重：6 → 5.5")
	_near(t, _cost(board(db, [[&"bone_broadsword", Vector2i.ZERO, &"counter"], [&"brass_gear", w]]), &"bone_broadsword"), 6.0, 0.001, "斜着还是 6")
	_near(t, AffixKinds.attack_cost(db.get_def(&"bone_broadsword")), 6.0, 0.001, "定义没被改")
	var low := AffixKinds.shift_cost(db.get_def(&"knife").combat.rules, -9.0)
	_near(t, (AffixKinds.attack_rule(low).costs[0] as ResourceCost).amount, 1.0, 0.001, "最低 1 点")


static func run_abreast_note(t: TestCase) -> void:
	t.begin("AFFIX-01 · 并肩：加了以后还不是最高的那面，提示写明")
	var db := Bags._db()
	var x := db.get_def(&"round_shield").shape.size_rotated(0).x
	var g := board(db, [[&"round_shield", Vector2i.ZERO, &"abreast"], [&"kite_shield", Vector2i(x, 0)]])
	t.check(String(_row(g, &"round_shield")["note"]).contains(UiText.t("affix.not_top")), "圆盾 6 挡 < 鸢盾 9 挡")
	var h := board(db, [[&"steel_round_shield", Vector2i.ZERO, &"abreast"], [&"round_shield", Vector2i(db.get_def(&"steel_round_shield").shape.size_rotated(0).x, 0)]])
	t.check(not String(_row(h, &"steel_round_shield")["note"]).contains(UiText.t("affix.not_top")), "自己最高就不写")


## 两只 2×2 左右挨着的包，甲在左、盾在右
static func run_seam(t: TestCase) -> void:
	t.begin("AFFIX-01 · 护缝：两件各在自己的包里、共边才算")
	var db := Bags._db()
	var wide: ItemDef = null
	for id in db.all_ids():
		var d := db.get_def(id)
		if d != null and d.is_bag and d.bag_accept_tags.is_empty() and d.shape.size_rotated(0) == Vector2i(4, 3) and d.shape.cell_count() == 12:
			wide = d
			break
	t.check(wide != null, "有一只 4×3 的包")
	if wide == null:
		return
	var mail := db.get_def(&"chain_mail")
	var ms := mail.shape.size_rotated(0)
	var g := GridInventory.new(Vector2i(12, 8), 0, true)
	g.place(ItemInstance.create(wide), Vector2i(0, 0))
	g.place(ItemInstance.create(wide), Vector2i(4, 0))
	var a := _give(ItemInstance.create(mail), &"seam")
	var b := ItemInstance.create(db.get_def(&"round_shield"))
	t.check(g.place(a, Vector2i(4 - ms.x, 0)) and g.place(b, Vector2i(4, 0)), "摆得下")
	_near(t, _stat(g, &"chain_mail", BattleStats.MAX_ARMOR), 154.0, 0.001, "140 + 14")
	g.remove(b.uid)
	g.place(b, Vector2i(6, 0))
	_near(t, _stat(g, &"chain_mail", BattleStats.MAX_ARMOR), 140.0, 0.001, "隔开就没有")
	t.eq(String(_row(g, &"chain_mail")["why"]), AffixKinds.need(&"seam"), "写差什么")
	g.remove(b.uid)
	g.remove(a.uid)
	t.check(g.place(a, Vector2i(3, 0)), "甲跨在两只包上")
	t.check(g.bag_of(a.uid) == g.bag_at(Vector2i(4, 0)) and g.whole_in(a.uid) == GridInventory.EMPTY_UID, "算右边那只的")
	_near(t, _stat(g, &"chain_mail", BattleStats.MAX_ARMOR), 140.0, 0.001, "没挨着甲或盾")
	t.check(g.place(b, Vector2i(1, 0)), "盾整件在左边那只，挨着甲")
	_near(t, _stat(g, &"chain_mail", BattleStats.MAX_ARMOR), 154.0, 0.001, "跨着的也算在自己那只包里")


static func run_price(t: TestCase) -> void:
	t.begin("AFFIX-01 · 坠铁、笨重、薄内衬：好处和代价一起")
	var db := Bags._db()
	var sword := board(db, [[&"bone_broadsword", Vector2i.ZERO, &"laden"]])
	_near(t, _stat(sword, &"bone_broadsword", BattleStats.DAMAGE), 22.0, 0.001, "伤害 18 + 4")
	_near(t, _cost(sword, &"bone_broadsword"), 7.0, 0.001, "耗耐 6 + 1")
	var plain := board(db, [[&"kite_shield", Vector2i.ZERO]])
	var kite := board(db, [[&"kite_shield", Vector2i.ZERO, &"bulky"]])
	_near(t, _stat(kite, &"kite_shield", BattleStats.BLOCK), 11.0, 0.001, "格挡 9 + 2")
	t.eq(ItemWeight.total(kite) - ItemWeight.total(plain), 2, "重 2")
	item(kite, &"kite_shield").state[ItemInstance.BENCHED_KEY] = true
	t.eq(ItemWeight.total(kite) - ItemWeight.total(plain), 2, "不参战也一样重")
	var mail := board(db, [[&"chain_mail", Vector2i.ZERO, &"thin"]])
	_near(t, _stat(mail, &"chain_mail", BattleStats.MAX_ARMOR), 128.0, 0.001, "护甲 140 − 12")
	var rt := CombatantRuntime.from_spec(_spec(mail), 0)
	var rt0 := CombatantRuntime.from_spec(_spec(board(db, [[&"chain_mail", Vector2i.ZERO]])), 0)
	_near(t, StatMath.to_float(rt.stat(BattleStats.MAX_STAMINA) - rt0.stat(BattleStats.MAX_STAMINA)), 2.0, 0.001, "耐力上限 +2")
	t.eq(_row(mail, &"chain_mail")["ok"], true, "没有条件，一直算")


static func run_run_weight(t: TestCase) -> void:
	t.begin("AFFIX-01 · 笨重算进单件重量，负重、移动预览和提示都从这里取")
	var db := Bags._db()
	var inst := _give(ItemInstance.create(db.get_def(&"kite_shield")), &"bulky")
	t.eq(ItemWeight.of_in(inst, null), ItemWeight.of(inst.def) + 2, "提示脚注的重量也算上")


static func run_process(t: TestCase) -> void:
	t.begin("AFFIX-01 · 刷新、补一条、转移都能出能转；转移不跨品类；旧词条照旧")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var db: ItemDatabase = c.items
	var sword := db.get_def(&"bone_broadsword")
	var data := {"v": 1, "src": "search", "slots": 2, "rolls": [{"id": "flat", "value": 1}]}
	t.check(AffixFill.candidates(sword, data, db).has(&"grip"), "补一条能出")
	data["rolls"].append({"id": "edge", "value": 2})
	t.check(AffixRefresh.candidates(sword, data, 1, db).has(&"laden"), "刷掉复杂那条能出新的")
	t.check(not AffixRefresh.candidates(sword, data, 0, db).has(&"laden"), "还留着贴边就不出")
	var meta := MetaState.new()
	meta.funds = 999
	meta.dust = 999
	var a := ItemInstance.create(sword)
	a.state[ItemAffixes.KEY] = {"v": 1, "src": "search", "slots": 1, "rolls": [{"id": "flat", "value": 1}]}
	var b := _give(ItemInstance.create(db.get_def(&"bone_spear")), &"laden")
	var shield := _give(ItemInstance.create(db.get_def(&"steel_round_shield")), &"bulky")
	for it in [a, b, shield]:
		t.check(meta.warehouse.try_add(it, true), "放进仓库")
	t.eq(AffixTransfer.pair_why(meta, a, shield), UiText.t("transfer.category"), "盾上的转不到武器")
	var p := AffixTransfer.plan(meta, a.uid, 0, b.uid, 0, db)
	t.eq(String(p["why"]), "", "同品类能转")
	var got := AffixTransfer.submit(meta, a.uid, 0, b.uid, 0, String(p["key"]), db)
	t.eq(String(got["why"]), "", "转好了")
	t.eq(String(((ItemAffixes.of(a)["rolls"] as Array)[0] as Dictionary)["id"]), "laden", "坠铁到了这把上")
	var old := {"v": 1, "src": "search", "slots": 1, "rolls": [{"id": "flat", "value": 3.0}]}
	var inst := ItemInstance.create(sword)
	inst.state[ItemAffixes.KEY] = old.duplicate(true)
	var back := ItemInstance.from_dict(inst.to_dict(), db)
	t.eq(int(((ItemAffixes.of(back)["rolls"] as Array)[0] as Dictionary)["value"]), 3, "旧存档里的值照用")


static func run_text(t: TestCase) -> void:
	t.begin("AFFIX-01 · 中英文都写得出，没有漏的记号")
	var db := Bags._db()
	var on := {&"grip": &"bone_broadsword", &"counter": &"bone_broadsword", &"laden": &"bone_broadsword", &"abreast": &"kite_shield", &"bulky": &"kite_shield",
		&"physic": &"chain_mail", &"seam": &"chain_mail", &"thin": &"chain_mail"}
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for id in on:
			var def := db.get_def(on[id])
			var line := AffixRefresh.line_text(def, "search", String(id), ItemAffixes.value_of(id, def))
			t.check(not line.contains("affix.") and not line.contains("%"), "%s：%s" % [lang, line])
			t.eq(AffixRefresh.need_text(String(id)) != "", AffixKinds.LINKED.has(id), "%s 联动条才有条件" % id)
	UiText.lang = was


static func run_tip_cost(t: TestCase) -> void:
	t.begin("AFFIX-01 · 悬浮窗的耐力消耗一行跟着配重、坠铁走，条件不成立就还是原来的数")
	var db := Bags._db()
	var w := db.get_def(&"bone_broadsword").shape.size_rotated(0)
	for row in [[&"counter", Vector2i(w.x, 0), 5.5], [&"counter", w, 6.0], [&"laden", w, 7.0]]:
		var g := board(db, [[&"bone_broadsword", Vector2i.ZERO, row[0]], [&"brass_gear", row[1]]])
		var full := str(ItemTooltip.describe_full(item(g, &"bone_broadsword"), g))
		var at := full.find(UiText.t("tip.f_stamina"))
		t.check(at >= 0 and full.substr(at, 260).contains(TextTemplate.num(row[2])), "%s：%s" % [row[0], full.substr(at, 260)])


static func run_section(t: TestCase) -> void:
	t.begin("词条栏（作者 12-24）：没有就不出；格挡、护甲写总值，固定后才拆；没成立的不算进总值")
	var db := Bags._db()
	var plain := board(db, [[&"chain_mail", Vector2i.ZERO]])
	t.eq(String(ItemTooltip.describe_full(item(plain, &"chain_mail"), plain)["affix"]), "", "没有词条不出这一栏")
	var w := db.get_def(&"chain_mail").shape.size_rotated(0)
	for row in [[Vector2i(w.x, 0), 152, true], [w, 140, false]]:
		var g := board(db, [[&"chain_mail", Vector2i.ZERO, &"physic"], [&"bandage", row[0]]])
		var full := ItemTooltip.describe_full(item(g, &"chain_mail"), g)
		t.check(Glossary.strip_bbcode(String(full["body"])).contains(str(row[1])), "护甲写 %d" % row[1])
		t.eq(String(full["pinned_body"]).contains("+12"), row[2], "拆分只在有差的时候写")
		t.check(not String(full["body"]).contains("+12") and String(full["affix"]).contains("+12"), "那份只写在词条栏")
	var store := _give(ItemInstance.create(db.get_def(&"chain_mail")), &"flat")
	t.check(Glossary.strip_bbcode(String(ItemTooltip.describe_full(store)["body"])).contains("148"), "仓库里也是总值")
