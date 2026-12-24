## 作者 2026-11-30：「让后勤的杂货铺出售打造基础道具用的材料，至少要完成第一个委托」——
## 杂货铺常备（[member StallDef.staple_ids]，不受 1 级只卖白货的上限）铁匠铺 1 级基础武器 / 防具配方的料，
## 新档只靠集市 1 级的货就能打出这几件，「照抄也要做得出」接下就能买齐做完
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
## 铁匠铺 1 级、不要科技的基础武器 / 防具配方（长剑、短弓要蓝料，不在常备里）
const BASIC := [&"smith_shortsword", &"smith_warhammer", &"smith_cleaver", &"smith_round_shield", &"smith_leather_armor"]


static func _l1_goods(rules: MarketRules, db: ItemDatabase) -> Dictionary:
	var out := {}     # 道具 id → 摊位
	for st in Market.stalls():
		for id in Market.catalogue(rules, db, st, 1):
			if not out.has(id):
				out[id] = st
	return out


## 按配方从 1 级集市买料：点名的照件数买，材料格买最便宜够格的（不买点名那几样）
static func _buy_for(m: MetaState, rules: MarketRules, db: ItemDatabase, r: SmithRecipeDef, goods: Dictionary) -> bool:
	for key in r.inputs:
		var id := StringName(String(key))
		if not goods.has(id):
			return false
		for _n in int(r.inputs[key]):
			if Market.buy_listed(m, rules, db, goods[id], id) == null:
				return false
	for slot in r.slots():
		var best: ItemDef = null
		for id in goods:
			var d := db.get_def(id)
			if r.inputs.has(id) or r.inputs.has(String(id)) or not SmithRecipeDef.slot_fits(slot, d):
				continue
			if best == null or Market.price_of(rules, d) < Market.price_of(rules, best):
				best = d
		if best == null:
			return false
		for _n in int(slot["count"]):
			if Market.buy_listed(m, rules, db, goods[best.id], best.id) == null:
				return false
	return true


static func run_staples_listed(t: TestCase) -> void:
	t.begin("杂货铺 1 级就常备基础配方的料（绿 / 蓝料也上架），升级以后照样在")
	var db := T110._db()
	var rules := Market.load_rules()
	var goods := Market.stall(&"goods")
	t.check(not goods.staple_ids.is_empty(), "杂货铺有常备货")
	for lv in [1, 2, 3]:
		var c := Market.catalogue(rules, db, goods, lv)
		t.check(goods.staple_ids.all(func(id: StringName) -> bool: return c.has(id)), "%d 级货单里有全部常备货" % lv)
		var seen := {}
		for id in c:
			seen[id] = true
		t.eq(seen.size(), c.size(), "%d 级不重复" % lv)
	t.eq([1, 2, 3].map(func(lv: int) -> bool: return Market.catalogue(rules, db, goods, lv).has(&"steel_ingot")), [false, true, true], "钢锭二级起卖")
	t.check(Market.catalogue(rules, db, Market.stall(&"arms"), 1).all(func(id: StringName) -> bool: return db.get_def(id).rarity == 0), "别的摊 1 级照旧只卖白货")


static func run_basic_recipes_from_market(t: TestCase) -> void:
	t.begin("新档只靠 1 级集市就能买齐并打出铁匠铺 1 级的基础武器 / 防具")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var rules := Market.load_rules()
	var goods := _l1_goods(rules, db)
	var recipes := SmithRecipeDef.load_all()
	for rid in BASIC:
		var r := SmithRecipeDef.find(recipes, rid)
		t.not_null(r, "有配方 %s" % rid)
		if r == null:
			continue
		var m := T110._meta()
		t.eq([Market.level(m), Smithy.level(m)], [1, 1], "新档集市、铁匠铺都是 1 级")
		m.funds = 1000
		t.check(_buy_for(m, rules, db, r, goods), "%s：料都买得到" % rid)
		t.eq(Smithy.can_forge(m, r, db), "", "%s：买齐就能打" % rid)
		var spent := 1000 - m.funds + r.funds
		t.check(spent <= 160, "%s：料加工钱 %d 金，新玩家买得起（≤ 160）" % [rid, spent])
		t.not_null(Smithy.forge(m, r, db), "%s：打出来了" % rid)
