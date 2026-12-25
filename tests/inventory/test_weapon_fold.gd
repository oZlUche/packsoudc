## 折起来：形状、存读、放不下拿在手上不丢、第一次出手晚 1 秒
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const ST := preload("res://tests/battle/test_stagger_01.gd")


static func run_shapes(t: TestCase) -> void:
	t.begin("折起来：四格 2×2，六格 2×3，五、七格缺一个角；格数、重量、价钱不变，展开是原来那份")
	var db := U1._db()
	for row in [[&"longsword", "11\n11"], [&"short_spear", "10\n11\n11"], [&"long_spear", "11\n11\n11"], [&"siege_spear", "10\n11\n11\n11"], [&"door_bar", "11\n11"], [&"balance_pole", "111\n011"]]:
		var it := ItemInstance.create(db.get_def(row[0]))
		var was := it.def
		WeaponFold.turn(it, true)
		t.eq(it.def.shape.to_bits(), row[1], String(row[0]))
		t.eq([it.def.shape.cell_count(), ItemWeight.of(it.def), ItemValue.of(it.def)], [was.shape.cell_count(), ItemWeight.of(was), ItemValue.of(was)], "不变")
		WeaponFold.turn(it, false)
		t.eq([it.def, it.state.has(WeaponFold.KEY)], [was, false], "展开")
	var n := 0
	for id: StringName in db.all_ids():
		var def := db.get_def(id)
		if def.shape == null or not def.has_tag(&"weapon"):
			continue
		if not WeaponFold.def_ok(def):
			continue
		n += 1
		var small := WeaponFold.folded_def(def)
		var size := small.shape.size_rotated(0)
		t.check(small.shape.is_valid() and (size.y if WeaponFold.lies_flat(def) else size.x) == 2, "%s 折成两排" % id)
		if def.adjacency != null:
			for field: String in ["grant_cells", "receive_cells", "load_cells"]:
				var marks: Array[Vector2i] = small.adjacency.get(field)
				t.check(marks.all(func(c: Vector2i) -> bool: return not small.shape.cells.has(c)), "%s 的标记在外面" % id)
				t.eq(marks.size(), mini((def.adjacency.get(field) as Array).size(), 8), "%s 的标记没丢" % id)
	t.check(n >= 40, "能折的 %d 件" % n)
	t.eq([WeaponFold.can(ItemInstance.create(db.get_def(&"shortsword"))), WeaponFold.can(ItemInstance.create(db.get_def(&"bag_leather")))], [false, false], "短的、包不能折")


static func run_place(t: TestCase) -> void:
	t.begin("折起来：原地折、原地展开，四个朝向；挤住了什么都不动")
	var db := U1._db()
	for rot in 4:
		var g := GridInventory.new(Vector2i(9, 9), 0, false)
		var it := U1._put(g, db, &"long_spear", Vector2i(2, 2), rot)
		var seq := it.placed_seq
		t.check(WeaponFold.turn_in_place(g, it, true), "朝向 %d 折" % rot)
		t.check(it.cells().all(func(c: Vector2i) -> bool: return g.cell_uid(it.origin + c) == it.uid), "格子对得上")
		t.eq(g.free_cell_count(), 81 - 6, "没留下旧格子")
		t.check(WeaponFold.turn_in_place(g, it, false), "朝向 %d 展开" % rot)
		t.eq([it.size(), g.free_cell_count(), it.placed_seq], [Vector2i(1, 6) if rot % 2 == 0 else Vector2i(6, 1), 81 - 6, seq], "展开，不算重新放")
	var tight := GridInventory.new(Vector2i(2, 3), 0, false)
	var held := ItemInstance.create(db.get_def(&"long_spear"))
	WeaponFold.turn(held, true)
	tight.place(held, Vector2i.ZERO)
	t.eq([WeaponFold.turn_in_place(tight, held, false), WeaponFold.is_folded(held.def), tight.get_item(held.uid)], [false, true, held], "展不开：原样")


static func run_still_hands(t: TestCase) -> void:
	t.begin("折起来：守着【定了不动】，折了要挪地方的就不折，说明原因，哪个位置都不丢")
	var db := U1._db()
	for rot in 2:
		for i in 6:
			var g := GridInventory.new(Vector2i(6, 6), 0, false)
			g.vow = BoardVow.new(BoardVow.STILL)
			var it := ItemInstance.create(db.get_def(&"longsword"))
			var at := Vector2i(i, 1) if rot == 0 else Vector2i(1, i)
			g.place(it, at, rot)
			var on := WeaponFold.turn_in_place(g, it, true)
			t.eq([on, WeaponFold.is_folded(it.def), g.get_item(it.uid), it.origin], [i < 5, i < 5, it, at], "朝向 %d 第 %d 格" % [rot, i])
			if on:
				t.check(WeaponFold.turn_in_place(g, it, false) and it.origin == at, "原地展开")
	var edge := GridInventory.new(Vector2i(6, 6), 0, false)
	edge.vow = BoardVow.new(BoardVow.STILL)
	var sword := ItemInstance.create(db.get_def(&"longsword"))
	edge.place(sword, Vector2i(5, 1))
	var drag := DragLayer.new()
	var said: Array[String] = []
	drag.fuse_refused.connect(func(text: String) -> void: said.append(text))
	(drag.fold_action(edge, sword).run as Callable).call()
	t.eq([drag.is_dragging(), said, edge.get_item(sword.uid)], [false, [edge.vow.refusal(edge, sword)], sword], "说清原因，留在原处")
	edge.vow.calm = func() -> bool: return true
	(drag.fold_action(edge, sword).run as Callable).call()
	t.eq([WeaponFold.is_folded(sword.def), edge.get_item(sword.uid), sword.origin], [true, sword, Vector2i(4, 1)], "休息点能折")
	drag.free()


static func run_hand(t: TestCase) -> void:
	t.begin("折起来：展不开就拿在手上；取消、放错都折回去放回原处，放好了才算展开")
	var db := U1._db()
	var a := GridInventory.new(Vector2i(2, 3), 1, false)
	var b := GridInventory.new(Vector2i(7, 7), 2, false)
	var drag := DragLayer.new()
	var views: Array[InventoryView] = []
	for g: GridInventory in [a, b]:
		var v := InventoryView.new()
		v.set_inventory(g)
		v.position = Vector2(0 if g == a else 600, 0)
		v.size = Vector2(g.size) * v.cell_px
		drag.register_view(v)
		views.append(v)
	var it := ItemInstance.create(db.get_def(&"long_spear"))
	WeaponFold.turn(it, true)
	a.place(it, Vector2i.ZERO)
	var press := func() -> void: (drag.fold_action(a, it).run as Callable).call()
	press.call()
	t.eq([drag.is_dragging(), WeaponFold.is_folded(it.def), a.has_item(it.uid)], [true, false, false], "展开着拿在手上")
	drag.cancel()
	t.eq([WeaponFold.is_folded(it.def), a.get_item(it.uid), it.origin, a.free_cell_count()], [true, it, Vector2i.ZERO, 0], "取消：折着回原处")
	press.call()
	t.check(not drag.drop_at(Vector2(24, 24)), "原来那块放不下")
	t.eq([WeaponFold.is_folded(it.def), a.get_item(it.uid)], [true, it], "也折着回原处")
	press.call()
	t.check(drag.drop_at(views[1].position + views[1].cell_origin_px(Vector2i(3, 0)) + Vector2(20, 20)), "放到大盘上")
	t.eq([WeaponFold.is_folded(it.def), b.get_item(it.uid), a.item_count(), it.size()], [false, it, 0, Vector2i(1, 6)], "展开了")
	press = func() -> void: (drag.fold_action(b, it).run as Callable).call()
	press.call()
	t.eq([drag.is_dragging(), WeaponFold.is_folded(it.def), b.has_item(it.uid)], [false, true, true], "地方够：原地折，不上手")
	# 展开着的长枪把另一件顶出来，那一件又没处去：两件都回原样
	b.remove(it.uid)
	a.place(it, Vector2i.ZERO)
	var small := GridInventory.new(Vector2i(1, 6), 3, false)
	var other := U1._put(small, db, &"iron_spear", Vector2i.ZERO)
	views[1].set_inventory(small)
	press = func() -> void: (drag.fold_action(a, it).run as Callable).call()
	press.call()
	t.check(drag.drop_at(views[1].position + Vector2(20, 20)), "顶掉铁矛")
	t.eq([drag.is_dragging(), small.get_item(it.uid)], [true, it], "铁矛在手上")
	drag.cancel()
	t.eq([small.get_item(other.uid), a.get_item(it.uid), WeaponFold.is_folded(it.def)], [other, it, true], "整个退回：长枪折着回去，一件没丢")
	for v in views:
		v.free()
	drag.free()


static func run_save(t: TestCase) -> void:
	t.begin("折起来：棋盘存读、出发带进局、赐福、摆法册都还折着")
	var db := U1._db()
	var g := GridInventory.new(Vector2i(4, 4), 0, false)
	var it := ItemInstance.create(db.get_def(&"long_spear"))
	WeaponFold.turn(it, true)
	g.place(it, Vector2i(1, 0))
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db)
	t.eq([back.items().size(), back.get_item(it.uid).cells(), JSON.stringify(back.to_dict())], [1, it.cells(), JSON.stringify(g.to_dict())], "存读一样")
	var into := GridInventory.new(Vector2i(4, 4), 0, false)
	RunState.place_layout(into, RunState.layout_of(g), db)
	t.eq([into.item_count(), into.items()[0].cells(), into.items()[0].origin], [1, it.cells(), Vector2i(1, 0)], "带进局")
	for faith: StringName in [&"brute", &"sun"]:
		var blessed := ItemInstance.create(it.def)
		if Blessings.bless_instance(blessed, db, faith) != null:
			t.eq([WeaponFold.is_folded(blessed.def), blessed.cells()], [true, it.cells()], "赐福以后还折着")
			t.eq(ItemInstance.from_dict(blessed.to_dict(), db).cells(), it.cells(), "再存读也是")
	var row: Dictionary = RepeatTrip.clean_row(JSON.parse_string(JSON.stringify(RepeatTrip.row_of(it))))
	var Book := preload("res://core/meta/layout_book.gd")
	t.eq([RepeatTrip.mark_of(it), Book.gaps(g, [row]).size(), Book.ghost(row, db).cells()], ["", 0, it.cells()], "摆法册认得")
	var wide := GridInventory.new(Vector2i(8, 8), 0, false)
	RunState.place_layout(wide, RunState.layout_of(g), db)
	t.eq(Book.gaps(wide, [row]).size(), 0, "大盘上也算摆好")
	t.check(WeaponFold.turn_in_place(wide, wide.items()[0], false) and Book.gaps(wide, [row]).size() == 1, "展开就不算摆好")
	it.close_run()
	WeaponFold.turn(it, true)
	it.close_run()
	t.check(WeaponFold.is_folded(it.def), "回营不会自己展开")


static func run_flip(t: TestCase) -> void:
	t.begin("折起来：折着用镜子翻过来，存读、带进局、赐福都不变；展开再折还是翻着的")
	var db := U1._db()
	for id: StringName in [&"short_spear", &"siege_spear"]:
		var g := GridInventory.new(Vector2i(2, 4), 0, false)     # 刚好装下：读回来变样就摆不下
		var it := ItemInstance.create(db.get_def(id))
		WeaponFold.turn(it, true)
		var straight := it.cells()
		t.check(Relics.lopsided(it.def.shape), "%s 折着左右不一样" % id)
		Relics.turn_over(it)
		t.check(g.place(it, Vector2i.ZERO) and it.cells() != straight, "翻过来摆下")
		var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db)
		var same := back.get_item(it.uid)
		t.check(same != null, "读回来还在背包里")
		if same != null:
			t.eq([same.cells(), WeaponFold.is_folded(same.def), Relics.is_flipped(same.def), JSON.stringify(back.to_dict())], [it.cells(), true, true, JSON.stringify(g.to_dict())], "存读一样")
		var into := GridInventory.new(Vector2i(2, 4), 0, false)
		RunState.place_layout(into, RunState.layout_of(g), db)
		t.eq([into.item_count(), into.items()[0].cells() if into.item_count() > 0 else []], [1, it.cells()], "带进局")
		var wide := GridInventory.new(Vector2i(9, 9), 0, false)
		wide.place(same, Vector2i(3, 0))
		t.check(WeaponFold.can(same) and WeaponFold.turn_in_place(wide, same, false), "能展开")
		t.eq(same.def, WeaponFold.plain(same.def), "展开是原来那份")
		var long := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(same.to_dict())), db)
		t.eq(long.cells(), same.cells(), "展开着存读")
		for one: ItemInstance in [same, long]:
			WeaponFold.turn(one, true)
			t.eq(one.cells(), it.cells(), "再折还是翻着的")
		if Blessings.bless_instance(it, db, &"sun") != null:
			t.eq(it.cells(), long.cells(), "赐福以后还翻着")


static func run_late(t: TestCase) -> void:
	t.begin("折起来：第一次出手晚 1 秒，间隔和伤害照旧")
	var db := U1._db()
	var g := GridInventory.new(Vector2i(8, 8), 0, false)
	var it := U1._put(g, db, &"long_spear", Vector2i.ZERO)
	var was := U1._fight(H._steady(U1._spec(g, 100000.0, 1000.0, 100.0)), U1._dummy(), 20.0)
	WeaponFold.turn_in_place(g, it, true)
	var now := U1._fight(H._steady(U1._spec(g, 100000.0, 1000.0, 100.0)), U1._dummy(), 21.0)
	t.eq(ST._times(now, it.uid), ST._times(was, it.uid).map(func(v: float) -> float: return snappedf(v + 1.0, 0.01)), "每一下都晚 1 秒")
	t.eq(U1._effect(now, "deal_damage").map(func(e: BattleEvent) -> int: return e.get_int(&"amount")), U1._effect(was, "deal_damage").map(func(e: BattleEvent) -> int: return e.get_int(&"amount")), "伤害一样")
	var spec := U1._spec(g, 1000.0)
	var rules: Array[AbilityRule] = []
	var packed := BattleInputCodec.encode(spec, rules, {})
	t.eq(BattleInputCodec.decode(packed, rules).item_of(it.uid).late, StatMath.ONE, "诊断包带得走")
	t.check((it.def.combat.rules[1] as AbilityRule).trigger is OnBattleStart, "定义上的规则没被改")
	t.eq(Stagger.first_times(spec), {it.uid: 1.0}, "棋盘上写的就是第一次出手的时候")
