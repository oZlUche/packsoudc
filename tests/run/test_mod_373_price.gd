extends RefCounted
## MOD-373：商店回售标价与破损折价。同名完好与破损件、金银、普通货、随身技能、缺定义；
## 不同店价倍率与临界小数的各步取整、保底、手续费；卖给商人后同一 UID 的回售挂价、重开时的挂价；
## 同名另一件不认作回售件，重复询价不动账。用隔离商店，只核定价。

const K := preload("res://core/run/mod_373/mod373_keys.gd")
const P := preload("res://core/run/mod_373/mod373_price.gd")
const Economy := preload("res://tests/run/test_economy.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _crystal(db: ItemDatabase, left: int) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(&"fire_crystal"))
	inst.state[WearProfile.CHARGES_KEY] = left
	return inst


static func cs_steps(db: ItemDatabase, rules: EconomyRules) -> Dictionary:
	return P.sell_steps(db.get_def(&"fire_crystal"), _crystal(db, 0), rules)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-373 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var shop := ShopSession.new(Economy._shop_node(), Economy._rules(), _db(), Wallet.new(0))
	t.eq(P.quote_all(shop, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_steps(t: TestCase) -> void:
	t.begin("MOD-373 · 逐步复算：普通货、金银、破损、随身技能、缺定义；不同倍率与临界小数")
	var db := _db()
	var rules := Economy._rules()
	var ok := true
	var bad: Array = []
	for mult in [1.0, 0.7, 1.1, 1.5, 2.0]:
		for shop_mult in [1.0, 1.25, 0.8]:
			rules.shop_price_mult = shop_mult
			for id in [&"knife", &"longsword", &"gold_nugget", &"gold_bar", &"fire_crystal", &"salve"]:
				var def := db.get_def(id)
				var b := P.buy_steps(def, rules, mult)
				var s := P.sell_steps(def, null, rules)
				var sb := P.sell_steps(def, _crystal(db, 0) if id == &"fire_crystal" else null, rules)
				if not (b["same"] and s["same"] and sb["same"]):
					ok = false
					bad.append([id, mult, shop_mult])
	t.check(ok, "6 件 × 5 种 buff 倍率 × 3 种店价倍率：买价、卖价、破损卖价逐步复算都与原价同（%s）" % str(bad))
	rules.shop_price_mult = 1.0
	var gold := P.buy_steps(db.get_def(&"gold_nugget"), rules, 2.0)
	t.eq([gold["kind"], gold["factor"]], ["bullion", rules.bullion_premium], "金银：只乘手续费，buff 与店价倍率都不吃")
	var knife := db.get_def(&"knife")
	var half := float(ItemValue.of(knife)) * 1.25
	var kb := P.buy_steps(knife, rules, 1.25)
	t.eq([kb["raw"], kb["rounded"]], [12.5, 13], "临界小数：%s × 1.25 = %s，半数向上取到 13" % [ItemValue.of(knife), str(half)])
	t.eq([cs_steps(db, rules)["broken_raw"], cs_steps(db, rules)["broken_rounded"], cs_steps(db, rules)["raw"], cs_steps(db, rules)["final"]], [320.0 * 0.16, 51.0, 25.5, 25], "破损魔晶石：售价 320 × 0.16 = 51.2 取整 51，× 0.5 = 25.5 向下取 25")
	var ks := P.sell_steps(knife, null, rules)
	t.eq([ks["list"], ks["raw"], ks["final"]], [ItemValue.of(knife), float(ItemValue.of(knife)) * 0.5, floori(float(ItemValue.of(knife)) * 0.5)], "卖价按不吃 buff 的售价 × 0.5，向下取整")
	var cs := P.sell_steps(db.get_def(&"fire_crystal"), _crystal(db, 0), rules)
	var cw := P.sell_steps(db.get_def(&"fire_crystal"), _crystal(db, 2), rules)
	t.eq([cs["broken"], cs["ratio"], cw["broken"]], [true, 0.16, false], "破损：同名件剩 0 次按 0.16 折，剩 2 次不折")
	t.check(int(cs["final"]) < int(cw["final"]), "破损卖价 %d 低于完好 %d" % [cs["final"], cw["final"]])
	var tiny := EconomyRules.new()
	tiny.shop_price_mult = 0.01
	var floor_b := P.buy_steps(knife, tiny, 1.0)
	t.eq([floor_b["rounded"], floor_b["floor1"], floor_b["final"], floor_b["same"]], [0, true, 1, true], "倍率极低：取整得 0，保底成 1")
	var miss := P.buy_steps(null, rules, 1.0)
	var miss_s := P.sell_steps(null, null, rules)
	t.eq([miss["kind"], miss["final"], miss["orig"], miss_s["final"], miss_s["orig"]], ["missing", 1, 1, 0, 0], "缺定义：买价按保底 1（原实现同），卖价 0")
	var belt := P.belt_steps(&"aid_pack", rules, 1.1)
	t.check(belt["defined"] and int(belt["final"]) == maxi(1, roundi(float(belt["price"]) * 1.1)), "随身技能：标价 %d × 1.1 → %d" % [belt["price"], belt["final"]])
	t.eq(P.belt_steps(&"zz_none", rules, 1.0)["final"], 0, "随身技能缺定义：0")


static func run_resale(t: TestCase) -> void:
	t.begin("MOD-373 · 回售：卖给商人后同一 UID 按收购价挂；同名另一件按原价；询价不动账；重开按售价")
	var db := _db()
	var rules := Economy._rules()
	var node := Economy._shop_node(11)
	var wallet := Wallet.new(500)
	var shop := ShopSession.new(node, rules, db, wallet, 0.0, 1.0)
	shop.home_board = GridInventory.new(Vector2i(6, 6), 1, true)
	shop.purse = 5000
	var whole := _crystal(db, 2)
	var broken := _crystal(db, 0)
	t.check(shop.board.try_add(whole, true), "完好魔晶石放上桌")
	shop.sync()
	t.check(shop.deal(), "卖出完好那颗")
	var whole_sell: int = P.sell_steps(whole.def, whole, rules)["final"]
	t.check(shop.board.try_add(broken, true), "破损魔晶石放上桌")
	shop.sync()
	t.check(shop.deal(), "卖出破损那颗")
	var broken_sell: int = P.sell_steps(broken.def, broken, rules)["final"]
	var before := P.ledger(shop)
	var q := P.quote_all(shop)
	t.check(q["unchanged"] and P.ledger(shop) == before, "全店询价：钱包、钱袋、回售表、桌上不变")
	var q2 := P.quote_all(shop)
	t.check(q2["unchanged"] and JSON.stringify(q2["rows"]) == JSON.stringify(q["rows"]), "重复询价结果相同，仍不动账")
	var by := {}
	for r in q["rows"]:
		by[int(r["uid"])] = r
	var tw: Dictionary = by[whole.uid]
	var tb: Dictionary = by[broken.uid]
	t.eq([tw["source"], tw["price"], tw["same"], tw["sold_in"]], ["resale", whole_sell, true, true], "完好那颗按 UID 挂收购价 %d（记号在）" % whole_sell)
	t.eq([tb["source"], tb["price"], tb["same"]], ["resale", broken_sell, true], "破损那颗按 UID 挂自己的收购价 %d，不借用同名那颗的" % broken_sell)
	t.check(tw["price"] != tb["price"], "同名两颗挂价不同，按 UID 区分")
	var others := (q["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["source"] == "list")
	t.check(not others.is_empty() and others.all(func(r: Dictionary) -> bool: return r["same"] and int(r["price"]) == int(r["list"])), "商人自己的货按售价挂（%d 件）" % others.size())
	t.eq(q["belt"].map(func(b: Dictionary) -> bool: return int(b["final"]) == int(b["orig"]) and int(b["offer"]) == int(b["orig"])), q["belt"].map(func(_b: Dictionary) -> bool: return true), "随身格挂价与复算同")
	shop.leave()
	var again := ShopSession.new(node, rules, db, wallet, 0.0, 1.0)
	var back := again.board.get_item(whole.uid)
	t.check(back != null, "重开同一家店：那颗还在商人棋盘上")
	var rt := P.tag_of(again, back)
	t.eq([rt["source"], rt["price"], rt["sold_in"]], ["list", again.price_of(back.def), true], "重开后按正常售价挂（回售表不进存档），卖出记号仍在")
	var bk := again.board.get_item(broken.uid)
	t.eq(P.tag_of(again, bk)["price"], P.tag_of(again, back)["price"], "重开后同名完好、破损挂价相同：买价不看破损")
