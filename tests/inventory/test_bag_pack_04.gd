## BAG-PACK-04：棋盘布袋（黑白格与重量）、井口袋（洞里悬一件）、分水袋（线两边）、套娃袋（左边比右边大），各三档
extends RefCounted

const TIERS := {
	"checker": [&"checker_bag", &"checker_bag_fine", &"checker_bag_master"], "well": [&"well_bag", &"well_bag_wide", &"well_bag_master"],
	"tide": [&"tide_line_bag", &"tide_line_bag_wide", &"tide_line_bag_master"], "nesting": [&"nesting_bag", &"nesting_bag_wide", &"nesting_bag_master"],
}
const FIRST_RARITY := {"checker": 2, "well": 2, "tide": 3, "nesting": 3}
const KNOBS := {"checker": ["cut"], "well": [], "tide": ["fast", "save"], "nesting": ["damage"]}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _grid(size := Vector2i(10, 8)) -> GridInventory:
	return GridInventory.new(size, 1, true)


static func _put(t: TestCase, g: GridInventory, def: ItemDef, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(def, rot)
	t.check(g.place(inst, at, rot), "%s 摆在 %s" % [def.id, at])
	return inst


static func _thing(bits: String, weapon := false, weight := 0) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"test_thing"
	def.shape = ItemShape.from_bits(bits)
	def.weight = weight
	if weapon:
		def.tags = [&"weapon"] as Array[StringName]
		def.combat = CombatProfile.new()
		def.combat.base_stats = {"damage": 100.0, "haste": 1.0, "stamina_cost": 100.0}
	return def


static func _stat(g: GridInventory, inst: ItemInstance, key: StringName) -> float:
	return StatMath.to_float(BattleCompiler.compile_board(g).stats_of(inst.uid).total_of(key))


## 包里第 [param c] 格（没转时的坐标）现在在棋盘哪一格
static func _at(bag: ItemInstance, c: Vector2i) -> Vector2i:
	return bag.origin + bag.def.shape.transform_point(c, bag.rotation)


static func run_catalog(t: TestCase) -> void:
	t.begin("BAG-PACK-04 · 四只包各三档：一档比一档大，数值最多多三成，说明留空，都在标准包池里，悬浮窗有规则")
	var db := _db()
	var ids: Array = BagPool.standard().candidates(db).map(func(e: BagPoolEntry) -> StringName: return e.bag)
	for kind: String in TIERS:
		var cells := 0
		var first := db.get_def(TIERS[kind][0])
		t.eq(first.rarity, FIRST_RARITY[kind], "%s 头一档的稀有度" % kind)
		for id: StringName in TIERS[kind]:
			var d := db.get_def(id)
			t.eq([OddBags.kind_of(d), d.description, ids.has(id), d.material != &""], [kind, "", true, true], "%s" % id)
			t.check(d.cell_count() > cells, "%s 比上一档大" % id)
			cells = d.cell_count()
			for k: String in KNOBS[kind]:
				t.check(float(d.pack[k]) >= float(first.pack[k]) and float(d.pack[k]) <= float(first.pack[k]) * 1.3, "%s 的 %s" % [id, k])
			for lang: String in ["zh", "en"]:
				UiText.lang = lang
				t.check(PackRules.tip_lines(ItemInstance.create(d), null).size() >= 1, "%s 有规则（%s）" % [id, lang])
			UiText.lang = "zh"
	t.eq(ItemValue.of(db.get_def(&"well_bag")), 12 * 30, "井口袋的洞不算钱")


static func run_checker(t: TestCase) -> void:
	t.begin("棋盘布袋：黑白一样多减重，差一格加 1；三档、四个朝向都一样；拿出去照旧")
	var db := _db()
	for id: StringName in TIERS["checker"]:
		for rot in 4:
			var g := _grid()
			var bag := _put(t, g, db.get_def(id), Vector2i(1, 1), rot)
			var cut := 1.0 - float(bag.def.pack["cut"]) / 100.0
			var two := _put(t, g, _thing("11", false, 20), bag.origin)
			t.eq(ItemWeight.of_in(two, g), roundi(20 * cut), "%s 转 %d：一黑一白" % [id, rot])
			var three := _put(t, g, _thing("111", false, 20), bag.origin + Vector2i(0, 1))
			t.eq(ItemWeight.of_in(three, g), 21, "%s 转 %d：差一格" % [id, rot])
			g.remove(three.uid)
			t.eq([ItemWeight.of(two.def), ItemWeight.total(g)], [20, roundi(20 * cut)], "总重跟着算")
	var g2 := _grid()
	_put(t, g2, db.get_def(&"checker_bag"), Vector2i(0, 0))
	var plus := _put(t, g2, _thing("010\n111\n010", false, 10), Vector2i(0, 0))
	t.eq(ItemWeight.of_in(plus, g2), 13, "十字：四格一色、中间另一色，差三格")


## 围着洞摆一圈：上、右、下、左各一件
static func _ring(t: TestCase, g: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var hole := OddBags.hole_of(bag.def)
	var out: Array[ItemInstance] = []
	for c: Vector2i in [hole.position + Vector2i.UP, Vector2i(hole.end.x, hole.position.y), Vector2i(hole.position.x, hole.end.y), hole.position + Vector2i.LEFT]:
		out.append(_put(t, g, _thing("1"), _at(bag, c)))
	return out


static func run_well(t: TestCase) -> void:
	t.begin("井口袋：四边挨够了才悬得进去，压在洞边上不行，不自动装进去，不参战；三档、四个朝向")
	var db := _db()
	for id: StringName in TIERS["well"]:
		for rot in 4:
			var g := _grid()
			var bag := _put(t, g, db.get_def(id), Vector2i(1, 1), rot)
			var need := int(bag.def.pack["sides"])
			var hole := OddBags.hole_of(bag.def)
			var spots := [_at(bag, hole.position), _at(bag, hole.end - Vector2i.ONE)]
			var at := Vector2i(mini(spots[0].x, spots[1].x), mini(spots[0].y, spots[1].y))
			var sword := _thing("11\n11", true)
			t.check(not g.can_place_def(sword, at, 0), "%s 转 %d：没挨着，悬不住" % [id, rot])
			t.eq(g.usable_cell_count(), bag.def.cell_count() - 4, "洞不算能放的格")
			var ring := _ring(t, g, bag)
			for i in 4 - need:
				g.remove(ring.pop_back().uid)
			t.check(not g.can_place_def(_thing("11"), at - Vector2i(1, 0), 0), "一半在洞里不行")
			var hung := _put(t, g, sword, at)
			t.eq([OddBags.hung(g, hung), OddBags.loose(g).size(), g.bag_of(hung.uid)], [true, 0, bag.uid], "悬着")
			var spec := BattleCompiler.compile_board(g)
			t.check(spec.item_of(hung.uid) == null, "不参战")
			g.remove(ring.pop_back().uid)
			t.eq(OddBags.loose(g), [hung] as Array[ItemInstance], "少一边就松了")
			var spot := hung.origin
			g.remove(hung.uid)
			hung.container_id = g.id
			t.check(g.place(hung, spot, 0), "拿起来又放回原处放得回")
	var g2 := _grid()
	var b2 := _put(t, g2, db.get_def(&"well_bag"), Vector2i(0, 0))
	var all := _ring(t, g2, b2)
	t.check(not g2.can_place_def(_thing("111"), Vector2i(1, 1), 0), "比洞大的放不进")
	t.check(not g2.can_place_def(all[0].def, Vector2i(1, 1), 0, all[0].uid), "撑着的那件自己挪进来，边就不够了")
	var n := 0
	while g2.try_add(ItemInstance.create(_thing("1"))):
		n += 1
	t.eq([n, g2.free_cell_count(), g2.cell_uid(Vector2i(1, 1))], [8, 0, 0], "自动装只装一圈")
	t.eq(g2.open_mask(_thing("1")), 0, "敌人摆东西也不进洞")


static func run_well_moves(t: TestCase) -> void:
	t.begin("井口袋：连包一起搬、转向、存读档，悬着的跟着走；松着也不丢；洞里放不下别的包；不能装夹层")
	var db := _db()
	var g := _grid()
	var bag := _put(t, g, db.get_def(&"well_bag"), Vector2i(0, 0))
	var hung: ItemInstance = null
	var ring := _ring(t, g, bag)
	hung = _put(t, g, _thing("11"), Vector2i(1, 1))
	# 撑着的重新摆一遍：棋盘里的先后变成悬着的在前
	for it in ring:
		var at := it.origin
		g.remove(it.uid)
		it.container_id = g.id
		g.place(it, at, 0)
	for to: Array in [[Vector2i(4, 2), 1], [Vector2i(2, 3), 2], [Vector2i(0, 0), 0]]:
		var load_ := g.detach_bag(bag.uid)
		t.check(g.attach_bag(load_, to[0], to[1]), "搬到 %s 转 %d" % to)
		t.eq([OddBags.well_of(g, hung), OddBags.loose(g).size(), g.item_count()], [bag, 0, 6], "都跟着")
	t.check(not g.can_place_bag(ItemShape.from_bits("11\n11").cells_rotated(0), Vector2i(1, 1)), "洞里放不下别的包")
	t.check(not FalseBottom.bag_ok(bag) and FalseBottom.bag_ok(ItemInstance.create(db.get_def(&"tide_line_bag"))), "井口袋不能装夹层，分水袋能")

	var real := _grid()
	var well := _put(t, real, db.get_def(&"well_bag"), Vector2i(0, 0))
	var inside := ItemInstance.create(db.get_def(&"copper_ore"))
	var posts: Array[ItemInstance] = []
	for c: Vector2i in [Vector2i(1, 0), Vector2i(3, 1), Vector2i(1, 3), Vector2i(0, 1)]:
		posts.append(_put(t, real, db.get_def(&"mint_bundle") if db.get_def(&"mint_bundle").cell_count() == 1 else db.get_def(&"copper_ore"), c))
	t.check(real.place(inside, Vector2i(1, 1), 0), "矿石悬着")
	real.remove(posts[2].uid)
	var again := GridInventory.from_dict(JSON.parse_string(JSON.stringify(real.to_dict())), db)
	t.eq([again.item_count(), OddBags.loose(again).size()], [real.item_count(), 1], "松着的读档还在，还是松着")
	t.eq(JSON.stringify(again.to_dict()), JSON.stringify(real.to_dict()), "存读档一字不差")
	t.eq(OddBags.well_of(again, again.get_item(inside.uid)).uid, well.uid, "还悬在那只包里")


static func run_tide(t: TestCase) -> void:
	t.begin("分水袋：线上快、线下省，碰到线的两样都没有；三档、四个朝向")
	var db := _db()
	for id: StringName in TIERS["tide"]:
		for rot in 4:
			var g := _grid()
			var bag := _put(t, g, db.get_def(id), Vector2i(1, 1), rot)
			var up := _put(t, g, _thing("1", true), _at(bag, Vector2i(0, 1)))
			var on := _put(t, g, _thing("1", true), _at(bag, Vector2i(1, 2)))
			var down := _put(t, g, _thing("1", true), _at(bag, Vector2i(2, 3)))
			var got := []
			for it: ItemInstance in [up, on, down]:
				got.append([snappedf(_stat(g, it, BattleStats.HASTE), 0.01), roundi(_stat(g, it, BattleStats.STAMINA_COST))])
			t.eq(got, [[snappedf(1.0 + float(bag.def.pack["fast"]) / 100.0, 0.01), 100], [1.0, 100], [1.0, 100 - int(bag.def.pack["save"])]], "%s 转 %d" % [id, rot])
	var g2 := _grid()
	_put(t, g2, db.get_def(&"tide_line_bag"), Vector2i(0, 0))
	t.eq(OddBags.tide_side(g2, _put(t, g2, _thing("1\n1\n1", true), Vector2i(0, 0))), 0, "跨在线上")


static func run_nesting(t: TestCase) -> void:
	t.begin("套娃袋：每件都比右边挨着的大，武器才加伤害；一样大不算，右边空着算；三档、四个朝向")
	var db := _db()
	for id: StringName in TIERS["nesting"]:
		for rot in 4:
			var g := _grid()
			var bag := _put(t, g, db.get_def(id), Vector2i(1, 1), rot)
			var up := 100 + int(bag.def.pack["damage"])
			var big := ItemInstance.create(_thing("1\n1", true))
			big.rotation = rot
			var a := _at(bag, Vector2i(0, 0))
			var b := _at(bag, Vector2i(0, 1))
			t.check(g.place(big, Vector2i(mini(a.x, b.x), mini(a.y, b.y)), rot % 2), "两格的在左")
			t.eq(roundi(_stat(g, big, BattleStats.DAMAGE)), up, "%s 转 %d：右边空着" % [id, rot])
			var small := _put(t, g, _thing("1", true), _at(bag, Vector2i(1, 0)))
			t.eq([roundi(_stat(g, big, BattleStats.DAMAGE)), roundi(_stat(g, small, BattleStats.DAMAGE))], [up, up], "大的在左")
			var same := _put(t, g, _thing("1"), _at(bag, Vector2i(2, 0)))
			t.eq([OddBags.nested(g, bag), roundi(_stat(g, big, BattleStats.DAMAGE))], [false, 100], "一样大：全袋都没有")
			g.remove(same.uid)
			_put(t, g, _thing("1"), _at(bag, Vector2i(2, 1)))
			t.check(OddBags.nested(g, bag), "隔着一格不算挨着")


static func run_mixed(t: TestCase) -> void:
	t.begin("和别的包一起：跨包的两边都不算，穿带归了主包只看主包那几格；折过角的包挨着照旧；这四只不能折、里面不能叠")
	var db := _db()
	var g := _grid()
	var bag := _put(t, g, db.get_def(&"checker_bag"), Vector2i(0, 0))
	_put(t, g, db.get_def(&"bag_small"), Vector2i(4, 0))
	var long := _put(t, g, _thing("111", false, 10), Vector2i(2, 0))
	t.eq([OddBags.checker_gap(g, long), ItemWeight.of_in(long, g)], [-1, 10], "跨着：两只都不算")
	t.check(BagStrap.apply(g, bag, long, 1)["ok"], "穿带系给棋盘布袋")
	t.eq([OddBags.checker_gap(g, long), ItemWeight.of_in(long, g)], [0, 5], "只看压在布袋里的两格")

	var g2 := _grid()
	var plain := _put(t, g2, db.get_def(&"bag_leather"), Vector2i(0, 0))
	t.check(BagFold.plain_def(plain.def), "皮革包能折")
	for kind: String in TIERS:
		for id: StringName in TIERS[kind]:
			t.check(BagFold.bag_why(ItemInstance.create(db.get_def(id))) == BagFold.X_BAG, "%s 不能折" % id)
	plain.state[BagFold.KEY] = [[2, 2, 3, 1]]
	var folded := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g2.to_dict())), db)
	var there := folded.get_item(plain.uid)
	t.check(there.def.shape.cells.has(Vector2i(3, 1)), "折好了")
	t.check(not folded.can_place_def(db.get_def(&"nesting_bag"), Vector2i(3, 0), 0), "折出来的角占着位置")
	var nest := _put(t, folded, db.get_def(&"nesting_bag"), Vector2i(4, 0))
	var blade := _put(t, folded, _thing("1", true), Vector2i(4, 1))
	_put(t, folded, _thing("11"), Vector2i(2, 1))
	t.eq([OddBags.nested(folded, nest), roundi(_stat(folded, blade, BattleStats.DAMAGE))], [true, 112], "折角里的东西不进套娃袋的规矩")

	var g3 := _grid()
	g3.stack_quota = 4
	g3.stack_mode = true
	_put(t, g3, db.get_def(&"nesting_bag"), Vector2i(0, 0))
	_put(t, g3, _thing("11"), Vector2i(0, 0))
	t.eq(BoardStack.why(g3, ItemInstance.create(_thing("1")), Vector2i(0, 0), 0), BoardStack.X_BAG, "这四只里不能叠")


static func run_swap(t: TestCase) -> void:
	t.begin("换包：原来的东西落在洞那几格的会脱落，别的留在原处")
	var db := _db()
	var g := _grid()
	var old := _put(t, g, db.get_def(&"war_pack"), Vector2i(0, 0))
	var mid := _put(t, g, _thing("1"), Vector2i(1, 1))
	var edge := _put(t, g, _thing("1"), Vector2i(0, 0))
	var res := g.replace_bag(old.uid, ItemInstance.create(db.get_def(&"well_bag")), {}, Vector2i(0, 0), 0)
	t.eq([res["ok"], res["shed"], g.has_item(edge.uid)], [true, [mid], true], "洞接不住")
