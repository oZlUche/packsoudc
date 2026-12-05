## 447（作者 2026-12-05）：散货摊材料、珍宝、零件、武器装备一起刷 —— 红色不进；每格先抽稀有度，再在同档所有道具里等权抽
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")


static func _meta(lv: int) -> MetaState:
	var m := T110._meta()
	m.facility_levels[Market.ID] = lv
	return m


static func run_candidates(t: TestCase) -> void:
	t.begin("447：散货摊候选里有材料、零件、珍宝和战斗道具；没有红色、金银、秘银锭")
	var db := T110._db()
	var rules := Market.load_rules()
	var cands := Market.loose_candidates(rules, db)
	for tag in [&"material", &"component", &"treasure", &"weapon", &"armor"]:
		t.check(cands.any(func(id: StringName) -> bool: return db.get_def(id).tags.has(tag)), "有 %s" % tag)
	t.check(not cands.any(func(id: StringName) -> bool: return db.get_def(id).rarity >= 5), "没有红色")
	t.check(not cands.any(func(id: StringName) -> bool: return db.get_def(id).is_bullion()), "没有金银")
	t.check(not cands.has(&"mithril_ingot"), "秘银锭不进")


static func run_uniform_in_tier(t: TestCase) -> void:
	t.begin("447：同一档稀有度里每件等权 —— 绿档抽 2 万次，每件次数和平均差不到 40%")
	var db := T110._db()
	var rules := Market.load_rules()
	var green: Array = Market.loose_candidates(rules, db).filter(func(id: StringName) -> bool: return db.get_def(id).rarity == 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 447
	var hits := {}
	var n := 20000
	for _i in n:
		var id := Market._draw(green.duplicate(), rules, db, rng)
		hits[id] = int(hits.get(id, 0)) + 1
	var mean := float(n) / green.size()
	t.check(green.all(func(id: StringName) -> bool: return absf(float(hits.get(id, 0)) - mean) < mean * 0.4), "绿档 %d 件、平均 %.0f 次" % [green.size(), mean])


static func run_restock(t: TestCase) -> void:
	t.begin("447：上 200 次货（2 级 6 格）材料和战斗道具都刷得出；同种子同货")
	var db := T110._db()
	var rules := Market.load_rules()
	var m := _meta(2)
	var seen := {}
	for _i in 200:
		Market.restock(m, rules, db, BagPool.standard())
		for i in m.market_stock.size():
			for tag in Market.def_at(m, db, i).tags:
				seen[tag] = true
	t.check(seen.has(&"material") and seen.has(&"weapon") and seen.has(&"treasure"), "材料、武器、珍宝都出过")
	var a := _meta(2)
	var b := _meta(2)
	Market.restock(a, rules, db, BagPool.standard())
	Market.restock(b, rules, db, BagPool.standard())
	t.eq(JSON.stringify(a.market_stock), JSON.stringify(b.market_stock), "同种子同货")
