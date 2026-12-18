## MOD-323：地图商店首次进货与货架实摆（只读核对）。真店对照：普通货不放回抽取、包和金银、写死的货架（同名多件、缺定义）、
## 空池、候选不足、同面积按抽中顺序、满盘金银让位、普通货摆不下丢掉；逐件核格、朝向、计价基准和售价；存读重开不重发；核对不占正式编号
extends RefCounted

const P := preload("res://core/run/mod_323/mod323_shop_stock.gd")


static func _econ() -> EconomyRules:
	return (load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules).duplicate()


static func _pool() -> BagPool:
	return load(ContentPaths.asset_file("bag_pools", "standard"))


static func _items() -> ItemDatabase:
	return TestSupport.content()["items"]


static func _node(s: int, content: Dictionary = {}) -> MapNode:
	var n := MapNode.new()
	n.content_seed = s
	n.content = content.duplicate(true)
	return n


## 开一家真店，和 plan 比。返回 [plan, session, diff]
static func _real(s: int, econ: EconomyRules, items: ItemDatabase, content: Dictionary = {}, depth: float = 0.0) -> Array:
	var node := _node(s, content)
	var before := ItemInstance._next_uid
	var p := P.plan(node, econ, items, depth, _pool())
	var kept := ItemInstance._next_uid == before
	var shop := ShopSession.new(node, econ, items, Wallet.new(), depth, 1.0, _pool())
	return [p, shop, P.compare(p, shop.board, econ), kept, node]


static func run_pool(t: TestCase) -> void:
	t.begin("MOD-323 · 普通货不放回抽取 + 包 + 金银：20 家真店逐件一样；抽中不重样；同面积按抽中顺序摆；核对不占正式编号")
	var items := _items()
	var econ := _econ()
	var bad: Array[String] = []
	var bags := 0
	var golds := 0
	for s in range(1, 21):
		var depth := float(s % 5) / 4.0
		var r := _real(s, econ, items, {}, depth)
		var p: Dictionary = r[0]
		if not (r[2] as Dictionary).is_empty() or not r[3]:
			bad.append("种子 %d：%s 占编号 %s" % [s, JSON.stringify(r[2]), not r[3]])
		var ids: Array = (p["drawn"] as Array).filter(func(d): return d["src"] == P.SRC_POOL).map(func(d): return d["id"])
		var uniq := {}
		for id in ids:
			uniq[id] = true
		if uniq.size() != ids.size() or ids.size() != econ.shop_stock:
			bad.append("种子 %d：抽中 %d 件、不重样 %d 件" % [s, ids.size(), uniq.size()])
		bags += (p["drawn"] as Array).filter(func(d): return d["src"] == P.SRC_BAG).size()
		golds += (p["drawn"] as Array).filter(func(d): return d["src"] == P.SRC_BULLION).size()
		var last_area := 1 << 20
		var last_k := -1
		for row in p["placed"]:
			var area := int(p["drawn"][row["k"]]["area"])
			if area > last_area or (area == last_area and int(row["k"]) < last_k):
				bad.append("种子 %d：摆放顺序（面积 %d、序号 %d）" % [s, area, row["k"]])
			last_area = area
			last_k = int(row["k"])
		for row in p["final"]:
			if int(row["basis"]) <= 0 and int(row["price"]) > 0:
				bad.append("种子 %d：%s 没有计价基准" % [s, row["id"]])
	t.eq(bad, [] as Array[String], "20 家逐件一样、抽中不重样、按面积大到小同面积按抽中顺序、都有计价基准")
	t.check(bags > 0 and golds > 0, "覆盖到包（%d）和金银（%d）" % [bags, golds])


static func run_fixed(t: TestCase) -> void:
	t.begin("MOD-323 · 节点写死的货架：同名多件照写的件数、缺定义单列；不抽、不加包和金银")
	var items := _items()
	var econ := _econ()
	econ.shop_bag_slot_chance = 1.0
	econ.bullion_slot_chance = 1.0
	var content := {ShopSession.FIXED_KEY: ["knife", "knife", "no_such_item_mod323", "longsword", "knife"]}
	var r := _real(3, econ, items, content)
	var p: Dictionary = r[0]
	t.eq(r[2], {}, "和真店逐件一样")
	t.eq(p["missing"], [{"n": 2, "id": "no_such_item_mod323"}], "缺定义：第 2 条单列")
	t.eq((p["drawn"] as Array).map(func(d): return d["id"]), ["knife", "knife", "longsword", "knife"], "照写的顺序、同名三件")
	t.eq((p["drawn"] as Array).filter(func(d): return d["src"] != P.SRC_FIXED), [], "写死的货架：不加包和金银")
	t.eq((r[1] as ShopSession).board.items().filter(func(v): return (v as ItemInstance).def.id == &"knife").size(), 3, "真店上三把小刀")


static func run_empty_and_short(t: TestCase) -> void:
	t.begin("MOD-323 · 空池与候选不足：池里只有几件就上几件，差额单列；空池只剩包和金银")
	var all := _items()
	var econ := _econ()
	econ.shop_bag_slot_chance = 0.0
	econ.bullion_slot_chance = 1.0
	var few := ItemDatabase.new()
	var bullion: Array = econ.bullion_weights(0.0).keys()
	t.check(not bullion.is_empty(), "规则里有金银（%s）" % [bullion])
	for id in [&"knife", &"longsword", &"salve"] + bullion:
		var d := all.get_def(id)
		if d != null:
			few.register(d)
	var r := _real(5, econ, few)
	var p: Dictionary = r[0]
	t.eq(r[2], {}, "候选不足：和真店一样")
	t.eq([p["pool"], p["short"]], [ShopSession.candidates(econ, few).size(), econ.shop_stock - ShopSession.candidates(econ, few).size()],
		"池 %d 件，差 %d 件" % [p["pool"], p["short"]])
	var none := ItemDatabase.new()
	for id in bullion:
		var d := all.get_def(id)
		if d != null:
			none.register(d)
	var r2 := _real(5, econ, none)
	var p2: Dictionary = r2[0]
	t.eq(r2[2], {}, "空池：和真店一样")
	t.eq([p2["pool"], (p2["drawn"] as Array).filter(func(d): return d["src"] == P.SRC_POOL).size(), p2["short"]], [0, 0, econ.shop_stock], "空池：一件普通货都没有")


static func run_full_board(t: TestCase) -> void:
	t.begin("MOD-323 · 满盘：普通货摆不下就丢；金银摆不下时让最小的一件普通货出来；真店一样")
	var items := _items()
	var econ := _econ()
	econ.shop_stock = 60
	econ.bullion_slot_chance = 1.0
	var room := 0
	var dropped := 0
	var bad: Array[String] = []
	for s in range(1, 31):
		var r := _real(s, econ, items, {}, 0.5)
		var p: Dictionary = r[0]
		if not (r[2] as Dictionary).is_empty():
			bad.append("种子 %d：%s" % [s, JSON.stringify(r[2])])
		dropped += 1 if not (p["dropped"] as Array).is_empty() else 0
		if p["gold"].get("how") == "room":
			room += 1
			var y: Dictionary = p["yielded"]
			var gk := int(p["gold"]["k"])
			var gold_id: String = p["drawn"][gk]["id"]
			if (p["final"] as Array).filter(func(row): return row["id"] == gold_id).is_empty():
				bad.append("种子 %d：让位后金银不在" % s)
			if (p["final"] as Array).size() != (p["placed"] as Array).size():
				bad.append("种子 %d：让位后件数变了（%s 让出、金银补进，件数应不变）" % [s, y["id"]])
	t.eq(bad, [] as Array[String], "30 家满盘的店逐件和真店一样；让位前后件数不变")
	t.check(dropped > 0, "覆盖到普通货摆不下（%d 家）" % dropped)
	t.check(room > 0, "覆盖到金银让位（%d 家）" % room)


static func run_reopen(t: TestCase) -> void:
	t.begin("MOD-323 · 存读重开不重发：同一个点再开、存档字典读回再开，货架原样，不再抽、不占新编号")
	var items := _items()
	var econ := _econ()
	var r := _real(11, econ, items)
	var p: Dictionary = r[0]
	var node: MapNode = r[4]
	var purse: int = (r[1] as ShopSession).purse
	var before := ItemInstance._next_uid
	var again := ShopSession.new(node, econ, items, Wallet.new(), 0.0, 1.0, _pool())
	t.eq(P.compare(p, again.board, econ), {}, "同一个点再开：货架原样")
	t.eq(again.purse, purse, "钱袋原样")
	var saved := JSON.parse_string(JSON.stringify(node.content)) as Dictionary
	var node2 := _node(11, saved)
	var back := ShopSession.new(node2, econ, items, Wallet.new(), 0.0, 1.0, _pool())
	t.eq(P.compare(p, back.board, econ), {}, "存档字典读回再开：货架原样")
	t.eq(ItemInstance._next_uid, before, "重开不占新编号（%d → %d）" % [before, ItemInstance._next_uid])
