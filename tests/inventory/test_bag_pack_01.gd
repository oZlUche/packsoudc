## BAG-PACK-01：镜面背囊、裂隙双袋（额外相邻）、百纳袋、贪婪之囊（开战护甲、催猎手），各三档
extends RefCounted

const HU := preload("res://tests/run/test_hunters.gd")
const TIERS := {
	"mirror": [&"mirror_pack", &"mirror_pack_fine", &"mirror_pack_master"], "rift": [&"rift_bag", &"rift_bag_long", &"rift_bag_master"],
	"patch": [&"patch_bag", &"patch_bag_fine", &"patch_bag_master"], "greed": [&"greed_pouch", &"greed_pouch_thick", &"greed_pouch_master"],
}
const ON := Vector2i(2, 1)


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _grid() -> GridInventory:
	return GridInventory.new(Vector2i(8, 6), 1, true)


static func _put(t: TestCase, g: GridInventory, def: ItemDef, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(def, rot)
	t.check(g.place(inst, at, rot), "%s 摆在 %s" % [def.id, at])
	return inst


## 一格的武器：[param cells] 这些邻格里有武器就 +5 伤害
static func _taker(cells: Array[Vector2i]) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"test_taker"
	def.tags = [&"weapon"] as Array[StringName]
	def.shape = ItemShape.from_bits("1")
	def.combat = CombatProfile.new()
	def.combat.base_stats = {"damage": 10.0}
	def.adjacency = AdjacencyProfile.new()
	def.adjacency.receive_cells = cells
	def.adjacency.receive_mods = [StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.ADD, 5.0)] as Array[StatModifier]
	return def


static func _round() -> ItemDef:
	return _taker([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] as Array[Vector2i])


static func _damage(g: GridInventory, inst: ItemInstance) -> float:
	return StatMath.to_float(BattleCompiler.compile_board(g).stats_of(inst.uid).total_of(BattleStats.DAMAGE))


static func run_catalog(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 四种包各三档：蓝、紫、金，说明留空，都在标准包池里（商店包位、尸体、集市包位都从这里抽）")
	var db := _db()
	var pool := BagPool.standard()
	var ids: Array = pool.candidates(db).map(func(e: BagPoolEntry) -> StringName: return e.bag)
	for kind: String in TIERS:
		for i in 3:
			var d := db.get_def(TIERS[kind][i])
			t.not_null(d, "%s 在" % TIERS[kind][i])
			if d == null:
				continue
			t.eq([d.is_bag, d.rarity, d.description, PackRules.kind_of(d)], [true, 2 + i, "", kind], "%s 稀有度与种类" % d.id)
			t.check(ids.has(d.id), "%s 抽得到" % d.id)
	t.eq(db.get_def(&"rift_bag").cell_count(), 2, "裂隙双袋每只两格")
	t.eq(db.get_def(&"rift_bag_long").cell_count(), 3, "紫档每只三格")


static func run_mirror(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 镜面：左右两格互相吃到邻接；拿走立刻还原；指定方向的不受影响；旋转、跨包照样")
	var db := _db()
	for rot in 4:
		var g := _grid()
		var bag := _put(t, g, db.get_def(&"mirror_pack"), ON, rot)
		var pair: Array = PackRules.seats(g, bag)[0]
		var a := _put(t, g, _round(), pair[0])
		t.check(is_equal_approx(_damage(g, a), 10.0), "转 %d：单独一件 10" % rot)
		var b := _put(t, g, _round(), pair[1])
		t.check(is_equal_approx(_damage(g, a), 15.0) and is_equal_approx(_damage(g, b), 15.0), "转 %d：两件各 15" % rot)
		g.remove(b.uid)
		t.check(is_equal_approx(_damage(g, a), 10.0), "转 %d：拿走一件，还原 10" % rot)
		_put(t, g, _taker([Vector2i(1, 0)] as Array[Vector2i]), pair[1])
		t.check(is_equal_approx(_damage(g, g.get_item(g.cell_uid(pair[1]))), 10.0), "转 %d：只认右边一格的不吃" % rot)
	var g2 := _grid()
	_put(t, g2, db.get_def(&"mirror_pack"), ON)
	_put(t, g2, db.get_def(&"bag_small"), ON + Vector2i(3, 0))
	var one := _put(t, g2, _round(), ON)
	var wide := _round()
	wide.shape = ItemShape.from_bits("11")
	_put(t, g2, wide, ON + Vector2i(2, 0))
	t.check(is_equal_approx(_damage(g2, one), 15.0), "右边那件跨在两只包上也算")


static func run_mirror_tiers(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 镜面三档：蓝只有第一排，紫两排取一排，金两排都算；同一件不连两次；本来挨着的不算")
	var db := _db()
	var want := {&"mirror_pack": 1, &"mirror_pack_fine": 1, &"mirror_pack_master": 2}
	for id: StringName in want:
		var g := _grid()
		_put(t, g, db.get_def(id), ON)
		for c in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1)]:
			_put(t, g, _round(), ON + c)
		t.eq(PackRules.links(g).size(), want[id], "%s 四格都摆：连 %d 对" % [id, want[id]])
		g.remove(g.cell_uid(ON))
		t.eq(PackRules.links(g).size(), 0 if id == &"mirror_pack" else 1, "%s 第一排拆了" % id)
	var g3 := _grid()
	_put(t, g3, db.get_def(&"mirror_pack_master"), ON)
	var tall := _round()
	tall.shape = ItemShape.from_ascii(["1", "1"])
	_put(t, g3, tall, ON)
	_put(t, g3, _round(), ON + Vector2i(2, 0))
	_put(t, g3, _round(), ON + Vector2i(2, 1))
	t.eq(PackRules.links(g3).size(), 1, "金档：竖着占两排的那件只连一次")
	var g4 := _grid()
	_put(t, g4, db.get_def(&"mirror_pack"), ON)
	var long := _round()
	long.shape = ItemShape.from_bits("11")
	_put(t, g4, long, ON)
	_put(t, g4, _round(), ON + Vector2i(2, 0))
	t.eq(PackRules.links(g4).size(), 0, "本来就挨着：不再连一次")


static func run_rift(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 裂隙双袋：两只都铺着才连；不同档不配；和镜面不往下传")
	var db := _db()
	var g := _grid()
	var left := _put(t, g, db.get_def(&"rift_bag"), Vector2i(0, 0))
	var a := _put(t, g, _round(), Vector2i(0, 0))
	t.eq(PackRules.twin_of(g, left), null, "一只：落单")
	_put(t, g, db.get_def(&"rift_bag_long"), Vector2i(7, 0))
	t.eq(PackRules.twin_of(g, left), null, "另一档的不配")
	_put(t, g, db.get_def(&"rift_bag"), Vector2i(4, 0), 1)
	var far: Vector2i = PackRules.seats(g, left)[0][1]
	var b := _put(t, g, _round(), far)
	t.check(is_equal_approx(_damage(g, a), 15.0) and is_equal_approx(_damage(g, b), 15.0), "两只都铺着（一只转过）：互相吃到")
	g.remove(b.uid)
	t.check(is_equal_approx(_damage(g, a), 10.0), "拿走一件：还原")
	var g2 := _grid()
	var m := _put(t, g2, db.get_def(&"mirror_pack"), Vector2i(0, 0))
	var x := _put(t, g2, _round(), PackRules.seats(g2, m)[0][0])
	_put(t, g2, _round(), PackRules.seats(g2, m)[0][1])
	_put(t, g2, db.get_def(&"rift_bag_master"), Vector2i(4, 2))
	_put(t, g2, db.get_def(&"rift_bag_master"), Vector2i(6, 2))
	for c in [Vector2i(4, 2), Vector2i(4, 4), Vector2i(6, 2), Vector2i(6, 4)]:
		_put(t, g2, _round(), c)
	t.eq(PackRules.links(g2).size(), 3, "镜面一对、金档裂隙两对")
	t.check(is_equal_approx(_damage(g2, x), 15.0), "每件只多一份，不再往下传")


static func run_patch(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 百纳袋：三、四、五类 +8 / +14 / +20，只取最高档；两只不相加；整件在包里才算")
	var db := _db()
	var goods := [&"iron_ore", &"brass_gear", &"ale", &"salve"]
	for i in 3:
		var def := db.get_def(TIERS["patch"][i])
		t.eq([PackRules.patch_armor(def, 2), PackRules.patch_armor(def, 3), PackRules.patch_armor(def, 4), PackRules.patch_armor(def, 5)],
			[0, 20, 32 if i > 0 else 20, [20, 32, 45][i]], "%s 各类数" % def.id)
	t.eq([PackRules.class_of(db.get_def(&"round_shield")), PackRules.class_of(db.get_def(&"leather_armor")), PackRules.class_of(db.get_def(&"shortsword")),
		PackRules.class_of(db.get_def(goods[0])), PackRules.class_of(db.get_def(goods[2])), PackRules.class_of(db.get_def(goods[3]))],
		[&"shield", &"armor", &"weapon", &"material", &"food", &"remedy"], "主类")
	var g := _grid()
	var bag := _put(t, g, db.get_def(&"patch_bag"), Vector2i(0, 0))
	for i in 3:
		var d := ItemDef.new()
		d.id = StringName("t_%d" % i)
		d.shape = ItemShape.from_bits("1")
		d.tags = [[&"weapon", &"food", &"material"][i]] as Array[StringName]
		_put(t, g, d, Vector2i(i, 0))
	t.eq([PackRules.classes_in(g, bag.uid), PackRules.armor(g, 0)], [3, 20], "三类 +20")
	var bag2 := _put(t, g, db.get_def(&"patch_bag"), Vector2i(4, 0))
	t.eq([PackRules.classes_in(g, bag2.uid), PackRules.armor(g, 0)], [0, 20], "多铺一只空的不多给")
	g.remove(g.cell_uid(Vector2i(2, 0)))
	t.eq(PackRules.armor(g, 0), 0, "拿走一类：没有")


static func run_greed_armor(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 贪婪之囊：每 30 金币 +8，上限 24 / 32 / 48；一局里按这一刻的现钱编译")
	var db := _db()
	for i in 3:
		var def := db.get_def(TIERS["greed"][i])
		t.eq([PackRules.greed_armor(def, 0), PackRules.greed_armor(def, 29), PackRules.greed_armor(def, 30), PackRules.greed_armor(def, 9999)], [0, 0, 8, [24, 32, 48][i]], "%s" % def.id)
	var s := _run()
	var before := _armor(s)
	_lay_greed(t, s, db)
	s.wallet = Wallet.new(45)
	t.check(is_equal_approx(_armor(s) - before, 8.0), "45 金币：+8")
	s.wallet.earn(500)
	t.check(is_equal_approx(_armor(s) - before, 24.0), "钱多了：封顶 +24")
	s.wallet.spend(545)
	t.check(is_equal_approx(_armor(s) - before, 0.0), "花光：没有")


static func _run() -> RunState:
	return HU._start(HU._content(), {}, null)


static func _armor(s: RunState) -> float:
	return StatMath.to_float(s.compile_player().baseline.total_of(BattleStats.MAX_ARMOR))


static func _lay_greed(t: TestCase, s: RunState, db: ItemDatabase) -> void:
	var bag := ItemInstance.create(db.get_def(&"greed_pouch"))
	t.check(s.board.try_add(bag, true), "铺得下贪婪之囊")


static func run_pairs(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 裂隙双袋成对：集市一次两只一个价；基地两只一起卖，落单的卖不掉；存读不丢")
	var db := _db()
	var m := MetaState.new(GameFlow.load_meta_rules())
	var rules := Market.load_rules()
	var def := db.get_def(&"rift_bag")
	m.funds = 10000
	var had := m.rack.count_of(def.id)
	var price := Market.price_of(rules, def)
	t.not_null(Market._take(m, rules, def), "买下")
	t.eq([m.rack.count_of(def.id) - had, 10000 - m.funds], [2, price], "一个价、两只")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), db, GameFlow.load_meta_rules())
	t.eq(back.rack.count_of(def.id), 2, "存读还是两只")
	var one := m.rack.first_of(def.id)
	var each := MetaState.sell_price_of(one)
	var purse := m.funds
	t.eq(m.sell_bag(one.uid), each * 2, "卖一只 = 两只一起，拿两份钱")
	t.eq([m.rack.count_of(def.id), m.funds - purse], [0, each * 2], "两只都走了")
	t.check(each * 2 < price, "买来就卖是亏的（%d → %d）" % [price, each * 2])
	var lone := ItemInstance.create(def)
	m.rack.insert(lone)
	t.eq(m.sell_bag(lone.uid), -1, "落单的卖不掉")
	t.eq(m.rack.count_of(def.id), 1, "还在")
	t.check(PackRules.has_odd([def]) and not PackRules.has_odd([def, def]) and PackRules.has_odd([def, db.get_def(&"rift_bag_long")]), "桌上按定义数双")


static func run_sources(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 尸体和局内商店：抽到裂隙双袋时都是两只；十二只都抽得到")
	var db := _db()
	var only := BagPool.new()
	only.fill_target = 1.0
	only.max_bags = 1
	var row := BagPoolEntry.new()
	row.bag = &"rift_bag"
	only.entries = [row] as Array[BagPoolEntry]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	t.eq(DropResolver.roll_bags({"dropped": [&"shortsword"]}, {}, only, -1, db, rng), [&"rift_bag", &"rift_bag"] as Array[StringName], "尸体给两只")
	var eco := EconomyRules.new()
	eco.id = &"t_pack"
	eco.shop_stock = 2
	eco.shop_bag_slot_chance = 1.0
	var n := MapNode.new()
	n.id = 1
	n.type = &"shop"
	n.content_seed = 5
	var shop := ShopSession.new(n, eco, db, Wallet.new(9999), 1.0, 1.0, only)
	var halves := shop.display_items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"rift_bag")
	t.eq(halves.size(), 2, "货架上两只")
	if halves.size() == 2:
		var mine := _grid()
		shop.home_board = mine
		_take_from(shop, mine, halves[0])
		t.check(shop.split_pair() and not shop.can_deal(), "只拿一只：成交不了")
		_take_from(shop, mine, halves[1])
		t.check(not shop.split_pair() and shop.can_deal(), "两只都拿：能成交")
	var seen := {}
	var std := BagPool.standard()
	for i in 6000:
		seen[BagPool.pick(std.candidates(db), rng)] = true
	for kind: String in TIERS:
		for id: StringName in TIERS[kind]:
			t.check(seen.has(id), "%s 抽到过" % id)


static func _take_from(shop: ShopSession, mine: GridInventory, inst: ItemInstance) -> void:
	(shop.pocket_of(inst.uid) if not shop.board.has_item(inst.uid) else shop.board).remove(inst.uid)
	mine.try_add(inst, true)
	shop.sync()


static func _hunted(def: HunterDef) -> RunState:
	var s: RunState = HU._start(HU._content(), {def.id: def}, HU._difficulty([def.id] as Array[StringName], 1, 4.0))
	s.wallet = Wallet.new(0)
	return s


static func run_greed_hunter(t: TestCase) -> void:
	t.begin("BAG-PACK-01 · 贪婪之囊加满：先预告，下一步最近的猎手多走一步，一张图一次；钱花掉就不算；没有猎手什么都不发生；进存档")
	var db := _db()
	var def := HU._first_def(HU._content()).duplicate(true) as HunterDef
	def.speed = 1
	def.sense_range = 99.0
	def.engage_range = 0.0
	def.territory_radius = 0.0
	def.behavior = ApproachBehavior.new()
	var plain := _hunted(def)
	var s := _hunted(def)
	_lay_greed(t, s, db)
	var told: Array = []
	s.hunters.hurried.connect(func(who: Hunter): told.append(who.uid))
	for run: RunState in [plain, s]:
		run.hunters.on_player_step()
	t.eq([s.hunters.greed, told.size()], ["", 0], "没钱：不预告")
	s.wallet.earn(89)
	for run: RunState in [plain, s]:
		run.hunters.on_player_step()
	t.eq(s.hunters.greed, "", "59 金币还没加满")
	s.wallet.earn(1)
	for run: RunState in [plain, s]:
		run.hunters.on_player_step()
	var h: Hunter = s.hunters.alive()[0]
	t.eq([s.hunters.greed, told, h.node_id], [HunterSystem.GREED_DUE, [h.uid], plain.hunters.alive()[0].node_id], "加满：预告了，这一步还没多走")
	t.eq(s.hunters.greed_hint(h), UiText.t("hunter.greed"), "猎手提示里写着")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.hunters.to_dict()))
	s.wallet.spend(30)
	t.eq(s.hunters.greed_hint(h), "", "花掉一些：提示收回")
	s.hunters.on_player_step()
	plain.hunters.on_player_step()
	t.eq([s.hunters.greed, h.node_id], ["", plain.hunters.alive()[0].node_id], "没多走，机会还在")
	s.hunters.restore(saved)
	t.eq(s.hunters.greed, HunterSystem.GREED_DUE, "预告进存档")
	s.wallet.earn(30)
	h = s.hunters.alive()[0]
	var far := s.hunters.distance_to_player(h)
	s.hunters.on_player_step()
	t.eq([s.hunters.greed, far - s.hunters.distance_to_player(h)], [HunterSystem.GREED_DONE, 2.0], "下一步：平时走一步，这次走了两步")
	far = s.hunters.distance_to_player(h)
	s.hunters.on_player_step()
	t.check(far - s.hunters.distance_to_player(h) <= 1.0 and s.hunters.greed == HunterSystem.GREED_DONE and told.size() == 1, "之后照旧，不再预告")
	var empty := _hunted(def)
	_lay_greed(t, empty, db)
	empty.wallet.earn(500)
	empty.hunters.has_spawned = true
	empty.hunters.on_player_step()
	empty.hunters.on_player_step()
	t.eq(empty.hunters.greed, "", "图上没有猎手：没有代价")
