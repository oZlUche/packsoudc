## BoardUndo：折法、叠放、衬板跟着撤回；退不成时搬回原样，东西一件不少
extends RefCounted

const Book := preload("res://core/meta/layout_book.gd")
const TB := preload("res://tests/meta/test_book_01.gd")


static func _rooms(m: MetaState, b: GridInventory) -> Callable:
	return func() -> Array: return [[b, m.rack] + m.warehouse.pages]


static func _made(db: ItemDatabase, m: MetaState, id: StringName, half := false) -> ItemInstance:
	var it := ItemInstance.create(db.get_def(id), 0)
	it.uid = m.allocate_uid()
	WeaponFold.turn(it, half)
	return it


static func _fill(db: ItemDatabase, m: MetaState) -> void:
	while m.warehouse.try_add(_made(db, m, &"ration"), true):
		pass


## 每件东西在哪、什么样子
static func _look(m: MetaState, b: GridInventory) -> Dictionary:
	var out := {}
	for box: ItemContainer in [b, m.rack] + m.warehouse.pages:
		for it: ItemInstance in box.items():
			out[it.uid] = [box.id, it.origin if box is GridInventory else Vector2i.ZERO, it.rotation, it.def.shape.to_bits(), it.state.duplicate(true)]
	return out


static func _pack(db: ItemDatabase, m: MetaState) -> GridInventory:
	var b := TB._board()
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(6, 0), Vector2i(0, 3), Vector2i(3, 3), Vector2i(6, 3)]:
		TB._put(db, m, b, &"bag_leather", at)
	return b


static func run_fold(t: TestCase) -> void:
	t.begin("撤回 · 照册子摆时折起来的长武器，撤回后回到原位、还是直的；旁边挤满也一样")
	var db := TB._db()
	for full: bool in [false, true]:
		var m := TB._meta()
		var b := _pack(db, m)
		var it := _made(db, m, &"antler_pike", true)
		t.check(b.place(it, Vector2i.ZERO), "折着放进背包")
		var rows := Book.rows_of(b)
		b.remove(it.uid)
		WeaponFold.turn(it, false)
		t.check((m.warehouse.pages[0] as GridInventory).place(it, Vector2i.ZERO), "直着放仓库左上角")
		if full:
			_fill(db, m)
		var was := _look(m, b)
		var undo := BoardUndo.of_items(_rooms(m, b))
		TB._lay(m, b, rows)
		t.check(b.has_item(it.uid) and WeaponFold.is_folded(it.def), "照着摆：折着")
		t.check(undo.rewind(), "撤得回")
		t.eq(_look(m, b), was, "和摆以前一样")


static func run_lost(t: TestCase) -> void:
	t.begin("撤回 · 清单 35 那一局：七件东西换了位置和折法，仓库别处塞满，撤回后一件不少")
	var db := TB._db()
	var m := TB._meta()
	var b := GridInventory.new(Vector2i(6, 3), RunState.BOARD_ID, false)
	var shed := m.warehouse.pages[0] as GridInventory
	# 每行：东西，照着摆以前 [在背包, 位置, 朝向, 折]，以后
	var rows := [
		[&"antler_pike", [true, Vector2i(0, 0), 1, false], [false, Vector2i(0, 0), 0, false]],
		[&"round_shield", [true, Vector2i(4, 0), 0, false], [false, Vector2i(2, 0), 0, false]],
		[&"club", [true, Vector2i(0, 1), 1, true], [false, Vector2i(4, 0), 3, true]],
		[&"antler_pike", [false, Vector2i(0, 0), 0, false], [true, Vector2i(2, 0), 1, false]],
		[&"antler_pike", [false, Vector2i(2, 0), 0, false], [true, Vector2i(4, 1), 0, true]],
		[&"club", [false, Vector2i(3, 0), 0, true], [true, Vector2i(1, 1), 3, true]],
		[&"antler_pike", [false, Vector2i(5, 0), 0, true], [true, Vector2i(0, 0), 0, true]],
	]
	var all: Array[ItemInstance] = []
	for row: Array in rows:
		all.append(_made(db, m, row[0]))
	_stand(t, all, rows, 1, b, shed)
	_fill(db, m)
	var was := _look(m, b)
	var undo := BoardUndo.of_items(_rooms(m, b))
	_stand(t, all, rows, 2, b, shed)
	t.check(undo.rewind(), "撤得回")
	t.eq(_look(m, b), was, "和摆以前一样")


static func _stand(t: TestCase, all: Array[ItemInstance], rows: Array, col: int, b: GridInventory, shed: GridInventory) -> void:
	for it in all:
		for box: GridInventory in [b, shed]:
			if box.has_item(it.uid):
				box.remove(it.uid)
	for i in all.size():
		var to: Array = rows[i][col]
		WeaponFold.turn(all[i], to[3])
		var box: GridInventory = b if to[0] else shed
		t.check(box.place(all[i], to[1], to[2]), "第 %d 件摆得下" % i)


static func run_random(t: TestCase) -> void:
	t.begin("撤回 · 仓库塞满、折的直的混着，随机照着摆再撤回：每次都退得回，一件不少")
	var db := TB._db()
	var rng := RandomNumberGenerator.new()
	rng.seed = 35
	var laid := 0
	for n in 60:
		var m := TB._meta()
		var b := _pack(db, m)
		var rows: Array = []
		for page in 2:
			for it: ItemInstance in b.items():
				if not it.def.is_bag:
					b.remove(it.uid)
					m.warehouse.try_add(it, true)
			for i in 6:
				var it := _made(db, m, [&"antler_pike", &"club", &"round_shield"][rng.randi() % 3])
				if rng.randi() % 2 == 0:
					WeaponFold.turn(it, true)
				if not b.try_add(it, true):
					m.warehouse.try_add(it, true)
			if page == 0:
				rows = Book.rows_of(b)
			else:
				for it: ItemInstance in b.items() + m.warehouse.items():     # 记下以后又有折起来、展开的
					if not it.def.is_bag and rng.randi() % 3 == 0:
						WeaponFold.turn_in_place(b if b.has_item(it.uid) else m.warehouse.pages[m.warehouse.page_of(it.uid)], it, not WeaponFold.is_folded(it.def))
		for i in rng.randi() % 5:
			m.warehouse.try_add(_made(db, m, &"round_shield"), true)
		_fill(db, m)
		for it: ItemInstance in m.warehouse.items():     # 留几处空
			if it.def.id == &"ration" and rng.randi() % 12 == 0:
				m.warehouse.remove(it.uid)
		var was := _look(m, b)
		var undo := BoardUndo.of_items(_rooms(m, b))
		TB._lay(m, b, rows)
		laid += 1 if _look(m, b) != was else 0
		if not undo.rewind() or _look(m, b) != was:
			t.check(false, "第 %d 次" % n)
	t.check(laid >= 10, "真的摆动了 %d 次" % laid)


static func run_steps(t: TestCase) -> void:
	t.begin("撤回 · 挪过再原地折：一步一步退，折法和位置都退；折角的包同样")
	var db := TB._db()
	var m := TB._meta()
	var b := _pack(db, m)
	var it := _made(db, m, &"antler_pike")
	b.place(it, Vector2i.ZERO)
	b.place(_made(db, m, &"ration"), Vector2i(1, 0))
	var undo := BoardUndo.of_items(_rooms(m, b))
	var seen := [_look(m, b)]
	b.remove(it.uid)
	it.container_id = b.id
	b.place(it, Vector2i(4, 0))
	undo.note()
	seen.append(_look(m, b))
	t.check(WeaponFold.turn_in_place(b, it, true), "原地折")
	t.check(undo.note(), "折也算一步")
	for i in [1, 0]:
		t.check(undo.undo(), "退")
		t.eq(_look(m, b), seen[i], "退到第 %d 步" % i)
	var bag: ItemInstance = b.get_item(b.bag_at(Vector2i(6, 3)))
	seen = [_look(m, b)]
	t.check(BagFold.apply(b, bag, [[Vector2i(2, 2), Vector2i(1, 3)]], 3)["ok"], "折角")
	t.check(undo.note() and undo.undo(), "折角也退得回")
	t.eq(_look(m, b), seen[0], "包恢复原样")


static func run_stack(t: TestCase) -> void:
	t.begin("撤回 · 叠着的收走、换层，都退回原来谁压着谁")
	var db := TB._db()
	var m := TB._meta()
	var b := _pack(db, m)
	var low := TB._put(db, m, b, &"round_shield", Vector2i(0, 1))
	var top := TB._put(db, m, b, &"knife", Vector2i(0, 0), 0, true)
	t.check(low != null and top != null and BoardStack.lower_of(b, top.uid) == low, "小刀压着盾")
	var was := _look(m, b)
	for picks: Array in [[low], [top], [top, low], [low, top]]:
		var undo := BoardUndo.of_items(_rooms(m, b))
		for it: ItemInstance in picks:
			b.remove(it.uid)
			m.warehouse.try_add(it, true)
		t.check(undo.rewind(), "撤得回")
		t.eq(_look(m, b), was, "叠放照旧")
	var turn := BoardUndo.of_items(_rooms(m, b))
	if BoardStack.swap_why(b, top.uid) == "":
		t.check(BoardStack.swap(b, top.uid) and turn.note() and turn.undo(), "换层也退得回")
		t.eq(_look(m, b), was, "换回来")


static func run_fail(t: TestCase) -> void:
	t.begin("撤回 · 原处已经放不下：什么也不动，折着的还折着，一件不少")
	var db := TB._db()
	var m := TB._meta()
	var b := _pack(db, m)
	var a := _made(db, m, &"antler_pike")
	var c := _made(db, m, &"club")
	b.place(a, Vector2i.ZERO)
	b.place(c, Vector2i(1, 0))
	var undo := BoardUndo.of_items(_rooms(m, b))
	b.remove(a.uid)
	b.remove(c.uid)
	WeaponFold.turn(a, true)
	WeaponFold.turn(c, true)
	b.place(a, Vector2i(3, 0))
	b.place(c, Vector2i(6, 0))
	_fill(db, m)
	var was := _look(m, b)
	b.set_blocked(Vector2i(1, 1), true)
	undo._now["rows"]["0:%d" % c.uid]["at"] = Vector2i(0, 0)     # 两件要回同一处
	t.check(not undo.rewind(), "退不成")
	t.eq(_look(m, b), was, "原样")


static func run_lining(t: TestCase) -> void:
	t.begin("撤回 · 垫着衬板的包收进包架再撤回，衬板还在")
	var db := TB._db()
	var m := TB._meta()
	var b := _pack(db, m)
	var bag: ItemInstance = b.get_item(b.bag_at(Vector2i.ZERO))
	bag.state[BagTune.KEY] = {"kind": BagTune.LINING, "lv": 1, "id": "x"}
	var undo := BoardUndo.of_items(_rooms(m, b))
	b.remove(bag.uid)
	m.put_bag(bag)
	t.check(not bag.state.has(BagTune.KEY), "进包架就拆了")
	t.check(undo.rewind() and b.has_item(bag.uid) and BagTune.kind_of(bag) == BagTune.LINING, "装回来")
