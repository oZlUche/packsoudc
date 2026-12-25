extends RefCounted

const Opening := preload("res://core/run/star_opening.gd")
const Grid := preload("res://core/run/star_grid.gd")
const Armor := preload("res://core/run/star_armor.gd")
const Items := preload("res://core/inventory/star_items.gd")


static func _bag(w: int, h: int) -> ItemInstance:
	var d := ItemDef.new()
	d.id = &"test_star_pack"
	d.is_bag = true
	d.shape = ItemShape.new()
	var cells: Array[Vector2i] = []
	for y in h:
		for x in w:
			cells.append(Vector2i(x, y))
	d.shape.cells = cells
	return ItemInstance.create(d)


static func run_opening(t: TestCase) -> void:
	t.begin("出征棋盘经尺，预估到实际战斗")
	var c := TestSupport.load_content()
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets)
	s.character = CharacterDef.new()
	s.character.weight_capacity = 48
	s.board = GridInventory.new(Vector2i(8, 6), 1, true)
	var bag := _bag(4, 2)
	t.check(s.board.place(bag, Vector2i.ONE), "经尺")
	for x in [1, 3]:
		t.check(s.board.place(ItemInstance.create(s.items.get_def(&"whetstone")), Vector2i(x, 1)), "实物磨刀石")
	var star := Opening.new()
	star.active_uid = bag.uid
	star.elements = Items.ELEMENTS
	for id in ["AA", "ABA"]:
		star.recipes.append({"id":id, "pattern":id, "boost":id, "learned":true, "enabled":true, "available":true})
	var input := CompileInput.of(CombatantBaseline.with_hp(100))
	t.eq(star.compile_into(input, s, false, 0), 0.0, "型号未授权")
	star.models[bag.def.id] = "ruler"
	t.eq(star.compile_into(input, s, false, 0), 8.0, "石座预估")
	t.eq(star.distance._last_ids[0], "", "预估不提交")
	var actual := CompileInput.of(CombatantBaseline.with_hp(100))
	t.eq(star.compile_into(actual, s, true, 0), 8.0, "实际读取")
	var me := BattleCompiler.compile(s.board, actual)
	var enemy := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
	var fight := BattleSim.run(me, enemy, RandomNumberGenerator.new(), 1.0)
	t.eq(fight.initial.sides[0].resources.armor[0], 8, "正式战斗初始护甲")
	var bandage := ItemInstance.create(s.items.get_def(&"bandage"))
	t.check(s.board.place(bandage, Vector2i(2, 1)), "地水地")
	var expected := minf(s.carry_weight(), s.carry_capacity()) * 0.3
	t.check(is_equal_approx(star.compile_into(CompileInput.new(), s, true, 0), expected), "真实负重")
	t.eq(star.distance.remaining(0), 4, "换名")
	star.sealed[bandage.uid] = true
	t.eq(star.compile_into(CompileInput.new(), s, false, 0), 0.0, "封存后休眠")
	star.distance.travel(4)
	t.eq(star.compile_into(CompileInput.new(), s, false, 0), 8.0, "到期恢复")
	t.eq(Armor.bonus([{"id":"AA"},{"id":"ABA"}], 60, 40, 20), 8.0, "同源取强保留独立石座")
	t.eq(Armor.bonus([{"id":"ABA","extra":{"A":1,"B":1}}], 60, 40, 10), 8.0, "超重封顶和强化差额")
	s.dispose()


static func run_grid(t: TestCase) -> void:
	t.begin("旋转包和跨包物件")
	var c := TestSupport.load_content()
	for rot in 4:
		var grid := GridInventory.new(Vector2i(8, 6), 1, true)
		var bag := _bag(4, 2)
		t.check(grid.place(bag, Vector2i.ONE, rot), "转包")
		for x in 2:
			var id := &"bandage" if x == 0 else &"salve"
			var pos := bag.origin + bag.def.shape.transform_point(Vector2i(x, 0), rot)
			t.check(grid.place(ItemInstance.create(c.items.get_def(id)), pos), "实物")
		t.eq(Grid.read(grid, bag.uid, "ruler", {&"bandage":"B", &"salve":"C"}, {})[0].text, "BC", "包内读取方向")
	var g := GridInventory.new(Vector2i(8, 6), 1, true)
	var fork := _bag(4, 4)
	t.check(g.place(fork, Vector2i.ZERO), "三岔盘")
	t.check(g.place(_bag(4, 2), Vector2i(4, 0)), "相邻包")
	t.check(g.place(ItemInstance.create(c.items.get_def(&"round_shield")), Vector2i.ONE), "交点多格物")
	t.check(g.place(ItemInstance.create(c.items.get_def(&"knife")), Vector2i(3, 1), 1), "跨包匕首")
	var lines := Grid.read(g, fork.uid, "fork", Items.ELEMENTS, {})
	t.eq(lines.size(), 3, "三线")
	var texts := lines.map(func(l: Variant) -> String: return l.text)
	texts.sort()
	t.eq(texts, ["A", "A", "AD"], "各线去重；跨着的匕首算在三岔盘里，只接它压着的那条线")
