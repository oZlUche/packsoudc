## 拖放不丢东西：整组拖按整组判断；随机拖单件、整包、整组到棋盘和箱子，一件不少，落点亮绿就一定放得成
extends RefCounted

const Rules := preload("res://tests/inventory/test_stack_01.gd")
const Drag := preload("res://tests/inventory/test_drag_layer.gd")
const IDS: Array[StringName] = [&"knife", &"round_shield", &"ration", &"shortsword", &"salve", &"beast_hide", &"antler_pike"]


## [背包, 箱子, 背包视图, 箱子视图, 拖拽层]
static func _desk(ground := false) -> Array:
	var b := GridInventory.new(Vector2i(9, 9), RunState.BOARD_ID, true)
	b.stack_quota = 4
	var chest := GridInventory.new(Vector2i(6, 6), 77, false)
	var vb := Drag._view(b, Vector2.ZERO)
	var vc := Drag._view(chest, Vector2(1000, 0))
	var drag := DragLayer.new()
	if ground:
		drag.stash = ItemStash.new(9, 0)
	drag.register_view(vb)
	drag.register_view(vc)
	return [b, chest, vb, vc, drag]


static func _close(d: Array) -> void:
	for i in [4, 2, 3]:
		(d[i] as Node).free()


static func _look(box: ItemContainer) -> Dictionary:
	var out := {}
	for it: ItemInstance in box.items():
		out[it.uid] = [it.origin, it.rotation, it.state.duplicate(true)]
	return out


## 框选 [param who] 整组，按住第一件拖到 [param to] 的 [param cell]。返回 [亮绿, 放成]
static func _haul(drag: DragLayer, from: InventoryView, who: Array[ItemInstance], to: InventoryView, cell: Vector2i) -> Array:
	var uids: Array[int] = []
	for it in who:
		uids.append(it.uid)
	uids.sort()
	from.set_selection(uids)
	from.grab_requested.emit(from, who[0].uid, Drag._center(from, who[0].origin + who[0].cells()[0]) - from.position)
	var p := Drag._center(to, cell)
	drag.update_preview(p)
	return [drag.is_group_drag(), drag.drop_ok_at(p), drag.drop_at(p)]


static func run_group(t: TestCase) -> void:
	t.begin("拖放不丢 · 清单 38：叠着的两件整组拖进箱子、横跨两只包，亮红、整组弹回；整组在一只包里照放")
	var c := Rules._content()
	for knife_first: bool in [true, false]:
		var d := _desk()
		var b: GridInventory = d[0]
		for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 4)]:
			Rules._put(c, b, &"bag_leather", at)
		var knife := ItemInstance.create(c.items.get_def(&"knife"))
		var shield := ItemInstance.create(c.items.get_def(&"round_shield"))
		if not knife_first:
			var id := knife.uid
			knife.uid = shield.uid
			shield.uid = id
		b.place(shield, Vector2i(0, 1))
		t.check(BoardStack.put(b, knife, Vector2i(0, 0), 0, true), "叠好")
		var was := _look(b)
		t.eq(_haul(d[4], d[2], [shield, knife], d[3], Vector2i(2, 2)), [true, false, false], "进箱子：红的，放不成")
		t.eq([_look(b), (d[1] as GridInventory).item_count()], [was, 0], "整组弹回，还叠着")
		t.eq(_haul(d[4], d[2], [shield, knife], d[2], Vector2i(2, 1)), [true, false, false], "横跨两只包：红的，放不成")
		t.eq(_look(b), was, "整组弹回，还叠着")
		t.eq(_haul(d[4], d[2], [shield, knife], d[2], Vector2i(3, 1)), [true, true, true], "整组进另一只包：放得成")
		t.eq([BoardStack.lower_of(b, knife.uid), shield.origin], [shield, Vector2i(3, 1)], "照旧叠着")
		_close(d)


static func run_rules(t: TestCase) -> void:
	t.begin("拖放不丢 · 守规矩时整组拖：两件同名的进不了背包；拿了的、随身的出不去；空手出门时看一眼落点不算带上了包")
	var c := Rules._content()
	var d := _desk()
	var b: GridInventory = d[0]
	var chest: GridInventory = d[1]
	Rules._put(c, b, &"bag_leather", Vector2i(0, 0))
	var pair: Array[ItemInstance] = [Rules._put(c, chest, &"knife", Vector2i(0, 0)), Rules._put(c, chest, &"knife", Vector2i(1, 0))]
	b.vow = BoardVow.new(BoardVow.EACH_ONCE)
	t.eq(_haul(d[4], d[3], pair, d[2], Vector2i(0, 0)), [true, false, false], "两把小刀：红的，放不成")
	t.eq([b.item_count(), chest.item_count()], [1, 2], "都还在箱子里")
	b.vow = null
	t.eq(_haul(d[4], d[3], pair, d[2], Vector2i(0, 0)), [true, true, true], "没立规矩：都进来")
	b.vow = BoardVow.new(BoardVow.NO_DROP)
	b.vow.note_placed(pair[1])
	_haul(d[4], d[2], pair, d[3], Vector2i(3, 3))
	t.eq([b.has_item(pair[1].uid), b.item_count() + chest.item_count()], [true, 3], "拿了的那把跟不出去，一件不少")
	b.vow = null
	_close(d)
	d = _desk()
	b = d[0]
	chest = d[1]
	b.vow = BoardVow.new(BoardVow.ONE_BAG)
	b.vow.open = true
	var goods: Array[ItemInstance] = [Rules._put(c, chest, &"bag_leather", Vector2i(0, 0)), Rules._put(c, chest, &"ration", Vector2i(3, 0))]
	(d[3] as InventoryView).set_selection([goods[0].uid, goods[1].uid] as Array[int])
	(d[3] as InventoryView).grab_requested.emit(d[3], goods[0].uid, Vector2.ONE)
	(d[4] as DragLayer).update_preview(Drag._center(d[2], Vector2i(0, 0)))
	(d[4] as DragLayer).cancel()
	t.check(b.vow.open, "还没带上包")
	_close(d)


static func run_random(t: TestCase) -> void:
	t.begin("拖放不丢 · 随机拖 400 局：立不立规矩、叠没叠、地上满没满，一件不少；亮绿就放得成，亮红就弹回")
	var c := Rules._content()
	var rng := RandomNumberGenerator.new()
	var moves := 0
	for n in 400:
		rng.seed = n
		var d := _desk()
		var drag: DragLayer = d[4]
		_scatter(c, rng, d)
		var boxes: Array = [d[0], d[1]]
		if rng.randi() % 3 > 0:
			drag.stash = ItemStash.new(9, rng.randi() % 2)     # 0 = 不限，1 = 只放得下一件
			boxes.append(drag.stash)
		for step in 6:
			var from: InventoryView = d[2 + rng.randi() % 2]
			var items := from.inventory.items()
			if items.is_empty():
				continue
			var was := _count(boxes)
			var lead: ItemInstance = items[rng.randi() % items.size()]
			from.set_selection([] as Array[int])
			if rng.randi() % 2 == 0:
				from.select_box(Vector2(rng.randf(), rng.randf()) * from.size, Vector2(rng.randf(), rng.randf()) * from.size)
				if from.selected_uids().size() >= 2:
					lead = from.inventory.get_item(from.selected_uids()[0])
			from.grab_requested.emit(from, lead.uid, Drag._center(from, lead.origin + lead.cells()[0]) - from.position)
			for hop in 4:     # 顶出来的接着拿在手上
				if not drag.is_dragging():
					break
				moves += 1
				if rng.randi() % 4 == 0:
					drag.rotate_dragged()
				if rng.randi() % 3 == 0:
					drag.toggle_stacking()
				var to: InventoryView = d[2 + rng.randi() % 2]
				var p := Drag._center(to, Vector2i(rng.randi() % to.inventory.size.x, rng.randi() % to.inventory.size.y))
				if rng.randi() % 8 == 0:
					p = Vector2(3000, 3000)     # 棋盘外
				drag.update_preview(p)
				var green := drag.drop_ok_at(p)
				if drag.drop_at(p) != green:
					t.check(false, "第 %d 局：亮的和放的不一样" % n)
			if drag.is_dragging():
				drag.cancel()
			if _count(boxes) != was:
				t.check(false, "第 %d 局第 %d 下：东西对不上" % [n, step])
				break
		_close(d)
	t.check(moves > 1500, "拖了 %d 下" % moves)


static func _scatter(c: TestSupport.Content, rng: RandomNumberGenerator, d: Array) -> void:
	var b: GridInventory = d[0]
	b.stack_quota = rng.randi() % 2 * 4
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 4), Vector2i(5, 5)]:
		if rng.randi() % 5 > 0:
			Rules._put(c, b, [&"bag_leather", &"quiver", &"potion_belt"][rng.randi() % 3], at, rng.randi() % 2)
	var rule: StringName = ([&""] + BoardVow.ALL)[rng.randi() % 6]
	for i in 14:
		var box: GridInventory = d[0 if rng.randi() % 3 > 0 else 1]
		var it := ItemInstance.create(c.items.get_def(IDS[rng.randi() % IDS.size()]))
		if rule == BoardVow.EACH_ONCE and box == b and b.items().any(func(o: ItemInstance) -> bool: return o.def.id == it.def.id):
			continue
		for go in 25:
			if BoardStack.put(box, it, Vector2i(rng.randi() % 9, rng.randi() % 9), rng.randi() % 4, box == b and rng.randi() % 2 == 0):
				break
	if rng.randi() % 3 == 0:
		(d[1] as GridInventory).try_add(ItemInstance.create(c.items.get_def(&"bag_leather")))
	if rule == &"":
		return
	b.vow = BoardVow.new(rule)
	for it: ItemInstance in b.items():
		if rule == BoardVow.ONE_BAG and it.def.is_bag:
			BoardVow.mark_sole(it)
		b.vow.note_placed(it)


static func _count(boxes: Array) -> Array:
	var out := []
	for box: ItemContainer in boxes:
		for it: ItemInstance in box.items():
			out.append(it.uid)
	out.sort()
	return out
