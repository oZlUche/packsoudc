## MAP06-E：第六张主图的根结、野蜂蜜、树心木、修枝刀、活根环。
## 五件都不进全局随机来源；修枝刀 = 铜锭 + 根结 ×2；野蜂蜜能下锅；
## 活根环每打赢一场往旁边的空格长一格，最多 6 格，一格 +15 生命上限；没空格不长；移动、旋转、存读后形状不变；带回基地缩回一格
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const KNOT := &"root_knot"
const HONEY := &"wild_honey"
const WOOD := &"heartwood"
const KNIFE := &"pruning_knife"
const BAND := &"living_band"


static func run_def(t: TestCase) -> void:
	t.begin("MAP06-E · 数据：五件都在、不进全局随机来源、说明留空；形状、重量、稀有度、材质照设计稿")
	var db := T110._db()
	var want := {KNOT: [1, 1, 1, "herb"], HONEY: [1, 1, 2, "flesh"], WOOD: [4, 7, 3, "wood"], KNIFE: [2, 2, 2, "metal"], BAND: [1, 1, 3, "wood"]}
	for id: StringName in want:
		var d: ItemDef = db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), ItemWeight.of(d), d.rarity, d.material], want[id], "%s：格数、重量、稀有度、材质" % id)
		t.check(d.is_no_random_source() and not db.ids().has(id), "%s 平时不在随机池" % id)
		t.eq(d.description + String(d.descriptions.get("en", "")), "", "%s 说明留空" % id)
	t.check((db.get_def(KNOT) as ItemDef).has_tag(&"material") and (db.get_def(WOOD) as ItemDef).has_tag(&"material"), "根结、树心木是材料，按材质进草药槽、木槽")
	t.check((db.get_def(HONEY) as ItemDef).has_tag(&"ingredient"), "野蜂蜜是食材")
	var recipe: SmithRecipeDef = null
	for r: SmithRecipeDef in SmithRecipeDef.load_all():
		if r.output == KNIFE:
			recipe = r
	t.not_null(recipe, "铁匠铺打得出修枝刀")
	if recipe != null:
		t.eq([recipe.inputs, recipe.group], [{&"copper_ingot": 1, KNOT: 2}, "blade"], "铜锭 ×1 + 根结 ×2")
		var spent := recipe.funds
		for id: StringName in recipe.inputs:
			spent += ItemValue.of(db.get_def(id)) * int(recipe.inputs[id])
		t.check(spent > ItemValue.of(db.get_def(KNIFE)), "料钱加工钱（%d）高过成品价（%d）" % [spent, ItemValue.of(db.get_def(KNIFE))])


## 一局，换上 6×4 的棋盘，两只小包并排；活根环放在左边那只的左上角
static func _setup(t: TestCase) -> Dictionary:
	var c := CS._content()
	var run := CS._start(c, null)
	t.not_null(run, "开得了局")
	if run == null:
		return {}
	var g := GridInventory.new(Vector2i(6, 4), run.board.id, true)
	g.place(ItemInstance.create(c.items.get_def(&"bag_small")), Vector2i.ZERO)
	g.place(ItemInstance.create(c.items.get_def(&"bag_small")), Vector2i(2, 0))
	var band := ItemInstance.create(c.items.get_def(BAND))
	g.place(band, Vector2i.ZERO)
	run.board = g
	GrowthModule.of(run).install(run)
	return {"run": run, "board": g, "band": band, "items": c.items}


static func _win(run: RunState, won: bool = true) -> void:
	run.events.battle_finished.emit(MapNode.new(), null, won)


static func _taken(inst: ItemInstance) -> Array:
	var out: Array = inst.cells().map(func(c: Vector2i) -> Vector2i: return inst.origin + c)
	out.sort()
	return out


## 棋盘的占格和实例说的一致
static func _agrees(g: GridInventory, inst: ItemInstance) -> bool:
	var on: Array = []
	for x in g.size.x:
		for y in g.size.y:
			if g.cell_uid(Vector2i(x, y)) == inst.uid:
				on.append(Vector2i(x, y))
	on.sort()
	return on == _taken(inst)


static func _max_hp(inst: ItemInstance) -> int:
	return int(inst.def.combat.base_stats["max_hp"])


static func run_band_grows(t: TestCase) -> void:
	t.begin("MAP06-E · 活根环：赢一场长一格，输了不长；旧格子不动、只在自己那只包里长；没空格就停")
	var f := _setup(t)
	if f.is_empty():
		return
	var run: RunState = f["run"]
	var g: GridInventory = f["board"]
	var band: ItemInstance = f["band"]
	var price := ItemValue.of_instance(band)
	var seq := band.placed_seq
	_win(run, false)
	t.eq(LivingBand.count(band), 1, "输了不长")
	var bag := g.bag_at(Vector2i.ZERO)
	var bag_cells := (g.get_item(bag) as ItemInstance).cells().size()
	for n in range(2, bag_cells + 1):
		var before := _taken(band)
		_win(run)
		t.eq(LivingBand.count(band), n, "第 %d 场后占 %d 格" % [n - 1, n])
		t.check(before.all(func(at: Vector2i) -> bool: return _taken(band).has(at)), "原来的格子都没动")
		t.check(_agrees(g, band), "棋盘占格和形状一致")
		t.eq(_max_hp(band), 15 * n, "生命上限 +%d" % (15 * n))
	t.eq([ItemValue.of_instance(band), ItemWeight.of_in(band, g), band.placed_seq], [price, 1, seq], "长大不涨价、不加重、不算重新放进来")
	_win(run)
	t.eq(LivingBand.count(band), bag_cells, "包满了不长，也不长到隔壁那只包里")
	run.dispose()


static func run_band_cap(t: TestCase) -> void:
	t.begin("MAP06-E · 活根环：最多 6 格；同种子长在同一处；旁边被占满就不长；托付、关进保险的不长")
	var db := T110._db()
	var shapes: Array = []
	for k in 2:
		var g := GridInventory.new(Vector2i(5, 5), 7)
		var band := ItemInstance.create(db.get_def(BAND))
		band.uid = 900
		g.place(band, Vector2i(2, 2))
		for i in 9:
			LivingBand.grow(g, band, 42)
		t.eq(LivingBand.count(band), LivingBand.MAX_CELLS, "长到 6 格为止")
		t.check(_agrees(g, band), "占格一致")
		shapes.append(_taken(band))
	t.eq(shapes[0], shapes[1], "同一颗种子长出同一个形状")
	var tight := GridInventory.new(Vector2i(2, 1), 8)
	var ring := ItemInstance.create(db.get_def(BAND))
	tight.place(ring, Vector2i.ZERO)
	tight.place(ItemInstance.create(db.get_def(KNOT)), Vector2i(1, 0))
	t.check(not LivingBand.grow(tight, ring, 1) and LivingBand.count(ring) == 1, "四周没空格不长")
	var f := _setup(t)
	if f.is_empty():
		return
	(f["band"] as ItemInstance).set_staked(true)
	_win(f["run"])
	t.eq(LivingBand.count(f["band"]), 1, "托付着的不长")
	(f["run"] as RunState).dispose()


static func run_band_moves(t: TestCase) -> void:
	t.begin("MAP06-E · 活根环：四个朝向都能接着长，移动、旋转、存读后形状和数值不变；读坏的当一格；带回基地缩回一格")
	var db := T110._db()
	for rot in 4:
		var g := GridInventory.new(Vector2i(8, 8), 7)
		var band := ItemInstance.create(db.get_def(BAND))
		g.place(band, Vector2i(3, 3))
		for i in 3:
			LivingBand.grow(g, band, 11)
		g.remove(band.uid)
		t.check(g.place(band, Vector2i(2, 2), rot), "转 %d 次放得下" % rot)
		var before := _taken(band)
		t.check(LivingBand.grow(g, band, 5), "转过之后还能长")
		t.check(before.all(func(at: Vector2i) -> bool: return _taken(band).has(at)) and _agrees(g, band), "旧格子不动、占格一致")
		var saved: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
		var back := GridInventory.from_dict(saved, db)
		var again := back.get_item(band.uid)
		t.not_null(again, "读档后还在")
		if again == null:
			continue
		t.eq([_taken(again), again.rotation, _max_hp(again)], [_taken(band), rot, 75], "读档后占格、朝向、数值一样")
		t.eq(JSON.stringify(back.to_dict()), JSON.stringify(g.to_dict()), "存档逐字节一样")
		t.check(LivingBand.grow(back, again, 5) and LivingBand.grow(g, band, 5), "读档后接着长")
		t.eq(_taken(again), _taken(band), "读档后和没读档长在同一处")
	var bad := ItemInstance.create(db.get_def(BAND)).to_dict()
	(bad["state"] as Dictionary)[LivingBand.KEY] = "?"
	t.eq(LivingBand.count(ItemInstance.from_dict(bad, db)), 1, "读不懂的当一格")
	var home := GridInventory.new(Vector2i(4, 4), 7)
	var kept := ItemInstance.create(db.get_def(BAND))
	home.place(kept, Vector2i.ZERO)
	LivingBand.grow(home, kept, 3)
	home.remove(kept.uid)
	t.check(MetaState.new()._adopt(kept), "能带回基地")
	t.eq([LivingBand.count(kept), _max_hp(kept), kept.state.has(LivingBand.KEY)], [1, 15, false], "回基地缩回一格")


static func run_band_battle(t: TestCase) -> void:
	t.begin("MAP06-E · 活根环：战斗里真加这么多生命上限")
	var db := T110._db()
	var g := GridInventory.new(Vector2i(6, 4), 7, true)
	g.place(ItemInstance.create(db.get_def(&"bag_small")), Vector2i.ZERO)
	var plain := _hp_of(g)
	var band := ItemInstance.create(db.get_def(BAND))
	g.place(band, Vector2i.ZERO)
	t.eq(StatMath.to_int(_hp_of(g) - plain), 15, "一格 +15")
	LivingBand.grow(g, band, 1)
	LivingBand.grow(g, band, 1)
	t.eq(StatMath.to_int(_hp_of(g) - plain), 45, "三格 +45")


static func _hp_of(g: GridInventory) -> int:
	return BattleCompiler.compile(g).max_hp
