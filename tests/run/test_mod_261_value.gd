extends RefCounted
## MOD-261：物品现值与本局新增价值。同一件铁矿在百宝囊、小包、跨两包与地面对照；本金等于 / 高于 / 一半 / 没有；
## 固定实例价（含摞数）与破损品；整板每 UID 只算一次、与原入口逐件对账；换位与改本金后旧报价失效；开关前后结算数一致；两轮存读。

const K := preload("res://core/run/mod_261/mod261_keys.gd")
const M := preload("res://core/run/mod_261/mod261_value.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	board.place(inst, at, rot)
	return inst


## 百宝囊 (0,0) 3×2、小包 (3,0) 2×2；a 在百宝囊、b 在小包、x 横跨两包
static func _board(db: ItemDatabase) -> Array:
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	_put(board, db, &"treasure_satchel", Vector2i(0, 0))
	_put(board, db, &"bag_small", Vector2i(3, 0))
	var a := _put(board, db, &"iron_ore", Vector2i(0, 0))
	var b := _put(board, db, &"iron_ore", Vector2i(4, 0))
	var x := _put(board, db, &"iron_ore", Vector2i(2, 1), 1)
	return [board, a, b, x]


## 原版结算那一段的两个数（金银跳过）
static func _settle(board: GridInventory) -> Array:
	var value := 0
	var net := 0
	for i in board.items():
		var item := i as ItemInstance
		if item.def.is_bullion():
			continue
		value += ItemValue.of_in(item, board)
		net += ItemValue.net_in(item, board)
	return [value, net]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-261 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "on"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")


static func run_places(t: TestCase) -> void:
	t.begin("MOD-261 · 同一件铁矿：百宝囊 / 小包 / 跨包 / 地面")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	t.check(board.has_item((s[3] as ItemInstance).uid), "跨两包的那件放上了")
	var ra := M.item(s[1], board)
	var rb := M.item(s[2], board)
	var rx := M.item(s[3], board)
	var rg := M.item(s[2], null)
	var own := ItemValue.of(db.get_def(&"iron_ore"))
	t.check(ra["bag"] == "treasure_satchel" and ra["mult"] == 1.25 and ra["full"] == maxi(1, roundi(own * 1.25)), "百宝囊：×1.25（%s）" % [ra["full"]])
	t.check(rb["bag"] == "bag_small" and rb["full"] == own, "小包：照原价")
	t.check(rx["bag"] == "" and rx["full"] == own, "跨包：不乘")
	t.check(rg["bag"] == "" and rg["full"] == own, "地面：不乘")
	t.check([ra, rb, rx, rg].all(func(r: Dictionary) -> bool: return r["matches"] and r["net"] == r["full"] and r["basis"] == -1), "没本金：净值 = 现值，四处都与原入口对上")


static func run_basis(t: TestCase) -> void:
	t.begin("MOD-261 · 本金：等于、高于、一半、没有；净值不负")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	var a: ItemInstance = s[1]
	var own := ItemValue.of_instance(a)
	a.set_basis(own)
	var eq := M.item(a, board)
	t.check(eq["net"] == 0 and eq["matches"], "本金 = 现值：净值 0")
	a.set_basis(own * 3)
	var hi := M.item(a, board)
	t.check(hi["net"] == 0 and hi["matches"], "本金高于现值：净值 0，不为负")
	a.set_basis(floori(own / 2.0))
	var half := M.item(a, board)
	t.check(half["matches"] and half["net"] == roundi(float(half["full"]) * float(own - floori(own / 2.0)) / float(own)), "本金一半：按比例乘包倍率（%s / %s）" % [half["net"], half["full"]])
	t.check(half["basis"] == floori(own / 2.0), "本金照列")


static func run_special(t: TestCase) -> void:
	t.begin("MOD-261 · 固定实例价（含摞数）与破损品")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	var a: ItemInstance = s[1]
	a.state["value"] = 7
	a.set_stack(3)
	var fx := M.item(a, board)
	t.check(fx["source"] == "override" and fx["unit"] == 7 and fx["stack"] == 3 and fx["own"] == 21 and fx["full"] == roundi(21 * 1.25) and fx["matches"], "固定价 7 × 3 摞 = 21，再乘百宝囊（%s）" % [fx["full"]])
	var c := ItemInstance.create(db.get_def(&"fire_crystal"))
	c.state[WearProfile.CHARGES_KEY] = 0
	var br := M.item(c, null)
	t.check(c.is_broken() and br["broken"] and br["own"] == maxi(1, int(roundf(float(ItemValue.of(c.def)) * c.def.wear.broken_value_ratio))) and br["matches"], "破损：按折价比例，至少 1（%s）" % [br["own"]])
	c.state["value"] = 5
	var bo := M.item(c, null)
	t.check(not bo["broken"] and bo["own"] == 5 and bo["matches"], "破损但有固定价：原版按固定价，不再折")


static func run_whole(t: TestCase) -> void:
	t.begin("MOD-261 · 整板：每 UID 一次、合计对账、换位与改本金后旧报价失效")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	var before := _settle(board)
	var w := M.whole(board)
	var uids: Array = (w["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var uniq := {}
	for u in uids:
		uniq[u] = true
	t.check(uids.size() == board.items().size() and uniq.size() == uids.size(), "每 UID 一行，包本身也算（%d 件）" % uids.size())
	t.check([w["value"], w["net"]] == before, "合计 = 原版结算两数（%s）" % [before])
	t.check((w["rows"] as Array).all(func(r: Dictionary) -> bool: return r["matches"]), "逐件与原入口对上")
	t.check(M.still_valid(w, board), "没动：报价有效")
	var a: ItemInstance = s[1]
	board.remove(a.uid)
	board.place(a, Vector2i(0, 2), 0)
	t.check(not M.still_valid(w, board), "挪出百宝囊：旧报价失效")
	var w2 := M.whole(board)
	t.check(int(w2["value"]) < int(w["value"]) and [w2["value"], w2["net"]] == _settle(board), "换位重算：少了包倍率，仍与原版对上")
	(s[2] as ItemInstance).set_basis(1)
	t.check(not M.still_valid(w2, board), "改本金：旧报价失效")
	var bars := board.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bullion())
	t.check(bars.is_empty() and (w2["skipped"] as Array).is_empty(), "板上没有金银，跳过列表为空")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-261 · 开关前后：结算战利分与余额不变；两轮存读")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	(s[1] as ItemInstance).set_basis(3)
	var dump := JSON.stringify(board.to_dict())
	var before := _settle(board)
	var off := M.whole(board, {K.KEY: false})
	var bad := M.whole(board, {K.KEY: 1})
	var on := M.whole(board)
	t.check(off == {"on": false, "why": "set"} and bad == {"on": false, "why": "bad_value"}, "关 / 坏值：只给开关结果")
	t.check(_settle(board) == before and JSON.stringify(board.to_dict()) == dump, "读前读后：结算两数与整板存档逐字一样")
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(GridInventory.from_dict(JSON.parse_string(dump), db).to_dict())), db)
	var on2 := M.whole(back)
	t.check([on2["value"], on2["net"]] == [on["value"], on["net"]] and on2["stamp"] == on["stamp"], "两轮存读：合计与布局戳一样")
	t.check((on2["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["uid"], r["full"], r["net"], r["basis"]]) == (on["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["uid"], r["full"], r["net"], r["basis"]]), "两轮存读：逐件一样（本金也存下）")
