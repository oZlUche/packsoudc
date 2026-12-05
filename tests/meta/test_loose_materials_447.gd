## 447（作者 2026-12-05「散货摊刷新的道具应该包括材料」）：散货摊也卖材料，每格按 loose_material_chance 先定出材料还是战斗道具
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")


static func _meta(lv: int) -> MetaState:
	var m := T110._meta()
	m.facility_levels[Market.ID] = lv
	return m


static func run_rules(t: TestCase) -> void:
	t.begin("447：规矩从资产读 —— 材料标签 material、每格出材料的机会 0.35")
	var rules := Market.load_rules()
	t.eq(rules.loose_material_tags, [&"material"] as Array[StringName], "材料标签")
	t.check(is_equal_approx(rules.loose_material_chance, 0.35), "每格 35% 出材料")


static func run_candidates(t: TestCase) -> void:
	t.begin("447：材料候选 —— 都带 material、不是战斗道具、绿起、不和战斗候选重；零件（component）和秘银锭不进")
	var db := T110._db()
	var rules := Market.load_rules()
	var mats := Market.loose_material_candidates(rules, db)
	var battle := Market.loose_candidates(rules, db)
	t.check(mats.size() >= 20, "材料候选够多（%d 件）" % mats.size())
	t.check(mats.all(func(id: StringName) -> bool: var d := db.get_def(id); return d.rarity >= 1 and d.tags.has(&"material") and not d.tags.any(func(tg: StringName) -> bool: return rules.battle_tags.has(tg))), "都是绿起的非战斗材料")
	t.check(not mats.any(func(id: StringName) -> bool: return battle.has(id)), "和战斗候选不重")
	t.check(not mats.has(&"mithril_ingot"), "秘银锭不进")
	t.check(not mats.any(func(id: StringName) -> bool: return db.get_def(id).tags.has(&"component") and not db.get_def(id).tags.has(&"material")), "零件不进")


static func run_share(t: TestCase) -> void:
	t.begin("447：上 300 次货（2 级 6 格），材料占比在 35% 上下 5% 内；同种子同货")
	var db := T110._db()
	var rules := Market.load_rules()
	var m := _meta(2)
	var mat := 0
	var all := 0
	for _i in 300:
		Market.restock(m, rules, db, BagPool.standard())
		for i in m.market_stock.size():
			all += 1
			if Market.def_at(m, db, i).tags.has(&"material") and not Market.def_at(m, db, i).tags.any(func(tg: StringName) -> bool: return rules.battle_tags.has(tg)):
				mat += 1
	var share := float(mat) / float(all)
	t.check(absf(share - 0.35) < 0.05, "材料占比 %.3f" % share)
	var a := _meta(2)
	var b := _meta(2)
	Market.restock(a, rules, db, BagPool.standard())
	Market.restock(b, rules, db, BagPool.standard())
	t.eq(JSON.stringify(a.market_stock), JSON.stringify(b.market_stock), "同种子同货")


static func run_zero_chance(t: TestCase) -> void:
	t.begin("447：机会填 0 就不出材料；填 1 就全是材料")
	var db := T110._db()
	var rules := Market.load_rules().duplicate() as MarketRules
	rules.loose_material_chance = 0.0
	var m := _meta(2)
	Market.restock(m, rules, db, BagPool.standard())
	t.check(range(m.market_stock.size()).all(func(i: int) -> bool: return Market.def_at(m, db, i).tags.any(func(tg: StringName) -> bool: return rules.battle_tags.has(tg))), "0：全是战斗道具")
	rules.loose_material_chance = 1.0
	Market.restock(m, rules, db, BagPool.standard())
	t.check(range(m.market_stock.size()).all(func(i: int) -> bool: return Market.def_at(m, db, i).tags.has(&"material")), "1：全是材料")
