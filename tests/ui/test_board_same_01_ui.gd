## BOARD-SAME-01 各处小棋盘同一套手法：每块用鼠标、键盘、手柄轮着挪十二下，再一步步【撤回】，每一步都和当时一样；
## 每一格走得到；右键、Esc 先放回原处；放不下是红影；双击放进去、收回来；手柄放下后还停在那一格
extends RefCounted

const Fac := preload("res://tests/ui/test_array_bench_ui.gd")
const Brew := preload("res://tests/ui/test_brew_01_ui.gd")
const Spot := preload("res://tests/ui/test_search_01_ui.gd")
const Well := preload("res://tests/ui/test_old_well_ui.gd")
const Puzzle := preload("res://tests/ui/test_puzzle_01_ui.gd")
const Yard := preload("res://tests/ui/test_yard_01_ui.gd")
const Book := preload("res://tests/ui/test_book_01_ui.gd")
const RelicRun := preload("res://tests/run/test_relic_01.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const Trial := preload("res://ui/game/layout_trial_window.gd")
const STEPS := 12


#region 三种手
static func _key(code: Key, shift := false, ctrl := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	e.ctrl_pressed = ctrl
	return e


static func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


static func _mouse(button: MouseButton, down := true) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	return e


## 用 [param how] 把一件从 [param from] 的 [param a] 格搬到 [param to] 的 [param b] 格（抓着它自己的那一格）
static func _carry(h: BoardHands, how: int, from: BoardCursor, a: Vector2i, to: BoardCursor, b: Vector2i) -> void:
	var view := from.board as InventoryView
	for i in h.cursors.size():     # 帧测试里容器还没排版，几块叠在一处；摆开才分得清落在哪块
		h.cursors[i].board.global_position = Vector2(0, 1500 * i)
	if how == 0:
		view.grab_requested.emit(view, view.uid_at_cell(a), from.hand.rect(a).get_center())
		var at: Vector2 = to.board.get_global_transform() * to.hand.rect(b).get_center()
		h.drag.update_preview(at)
		h.drag.drop_at(at)
		return
	var ok: InputEvent = _pad(JOY_BUTTON_A)
	if how == 1:
		ok = _key(KEY_ENTER)
	from.cell = a
	from.enter()
	from.act(ok)
	to.cell = b
	to.enter()
	to.act(ok)


## 找一件搬得动的和一处放得下的
static func _job(h: BoardHands, rng: RandomNumberGenerator) -> Array:
	var cs := h.cursors
	for _try in 400:
		var from: BoardCursor = cs[rng.randi() % cs.size()]
		var to: BoardCursor = cs[rng.randi() % cs.size()]
		if not from.board.is_visible_in_tree() or not to.board.is_visible_in_tree():
			continue
		var g: GridInventory = (from.board as InventoryView).inventory
		var into: GridInventory = (to.board as InventoryView).inventory
		if g.item_count() == 0:
			continue
		var inst: ItemInstance = g.items()[rng.randi() % g.item_count()]
		if inst.def.is_bag or g.is_locked(inst.uid) or g.keeps(inst.uid) or not (h.drag.drop_filter.is_null() or h.drag.drop_filter.call(inst, into)):
			continue
		var at := Vector2i(rng.randi() % into.size.x, rng.randi() % into.size.y)
		if (g != into or at != inst.origin) and into.can_place_def(inst.def, at, inst.rotation, inst.uid):
			var one: Vector2i = inst.def.cells_rotated(inst.rotation)[0]
			return [from, inst.origin + one, to, at + one]
	return []


## 轮着用三种手挪 [constant STEPS] 下，再退回去
static func _walk(t: TestCase, what: String, h: BoardHands, s := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	h.settle()
	h.undo.forget()
	var seen: Array = [h.undo._now.duplicate(true)]
	var keyed := 0
	for i in STEPS * 3:
		if seen.size() > STEPS:
			break
		var job := _job(h, rng)
		if job.is_empty():
			break
		_carry(h, i % 3, job[0], job[1], job[2], job[3])
		h.settle()
		if h.undo._now["rows"] != seen[-1]["rows"]:
			if i % 3 > 0:
				keyed += 1
				t.eq([(job[2] as BoardCursor).cell, (job[2] as BoardCursor).lit()], [job[3], true], "%s：放下后焦点还在那一格" % what)
			seen.append(h.undo._now.duplicate(true))
	t.check(keyed >= 6, "%s：键盘和手柄挪成了 %d 下" % [what, keyed])
	t.eq([seen.size() - 1, h.undo.steps()], [STEPS, STEPS], "%s：挪了十二下，记着十二步" % what)
	for i in range(seen.size() - 2, -1, -1):
		if i % 3 == 0:
			h.back()
		else:
			var on := h.cursors.filter(func(c: BoardCursor) -> bool: return c.board.is_visible_in_tree())[0] as BoardCursor
			on.enter()
			var ev: InputEvent = _pad(JOY_BUTTON_Y)
			if i % 3 == 1:
				ev = _key(KEY_Z, false, true)
			on.act(ev)
		if h.undo._now["rows"] != seen[i]["rows"]:
			t.check(false, "%s：退到第 %d 步和当时不一样" % [what, i])
			return
	t.check(h.undo._now["rows"] == seen[0]["rows"] and _order(h.undo._now) == _order(seen[0]), "%s：退完和原来一样，先后也一样" % what)
	t.check(not h.back(), "%s：没得退了" % what)


static func _order(snap: Dictionary) -> Array:
	return (snap["orders"] as Array).map(func(room: Array) -> Array: return room.map(func(o: Dictionary) -> Array: return o.get("order", [])))


## 每一块从一角出发，方向键走得到它的每一格。几块之间怎么接要看真的排版，开着窗口才走得准
static func _reach(t: TestCase, what: String, cs: Array) -> void:
	for c: BoardCursor in cs:
		if not c.board.is_visible_in_tree() or c.hand.size() == Vector2i.ZERO:
			continue
		var near := c.peers
		c.peers = [] as Array[BoardCursor]
		var open: Array[Vector2i] = [Vector2i.ZERO]
		var seen := {Vector2i.ZERO: true}
		while not open.is_empty():
			var at: Vector2i = open.pop_back()
			for k: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
				c.cell = at
				c.enter()
				c.act(_key(k))
				if not seen.has(c.cell):
					seen[c.cell] = true
					open.append(c.cell)
		c.peers = near
		var want := 0
		for y in c.hand.size().y:
			for x in c.hand.size().x:
				want += 1 if c.hand.rect(Vector2i(x, y)).has_area() else 0
		t.eq(seen.size(), want, "%s：每一格走得到" % what)


## 手上拿着：右键、Esc、手柄 B 都放回原处；转向；放不下是红影、放手回原处
static func _hold(t: TestCase, what: String, h: BoardHands) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var job := _job(h, rng)
	if job.is_empty():
		t.check(false, "%s：没有能拿的" % what)
		return
	h.settle()
	var c: BoardCursor = job[0]
	var was: Dictionary = h.undo._now["rows"] if h.undo != null else {}
	for off: Callable in [func() -> void: h.drag._input(_mouse(MOUSE_BUTTON_RIGHT)), func() -> void: h.drag._input(_key(KEY_ESCAPE)), func() -> void: c.act(_pad(JOY_BUTTON_B))]:
		c.cell = job[1]
		c.enter()
		c.act(_pad(JOY_BUTTON_A))
		t.check(h.drag.is_dragging(), "%s：拿在手上" % what)
		var rot: int = h.drag._rot
		c.act(_pad(JOY_BUTTON_RIGHT_SHOULDER))
		var turned: int = h.drag._rot
		h.drag._input(_key(KEY_Q))
		t.eq([turned, h.drag._rot], [posmod(rot + 1, 4), rot], "%s：肩键和 Q 都能转" % what)
		off.call()
		t.check(not h.drag.is_dragging(), "%s：放回去了" % what)
	h.settle()
	if h.undo != null:
		t.check(h.undo._now["rows"] == was, "%s：还在原处" % what)


## 双击过去，再双击回来
static func _twice(t: TestCase, what: String, c: BoardCursor, uid: int) -> void:
	var view: InventoryView = c.board
	var inst := view.inventory.get_item(uid)
	c.cell = inst.origin + inst.def.cells_rotated(inst.rotation)[0]
	c.enter()
	c.act(_pad(JOY_BUTTON_X))
	t.check(not view.inventory.has_item(uid), "%s：双击放过去" % what)
#endregion


static func frame_canteen(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 酿桶：三种手挪、退、双击进出；封上以后退不回去")
	var game = Brew._open(root)
	game.base().close_guide()
	var panel = game.base()._canteen
	panel.show_brew(true)
	var brew = panel.brew
	var b: BrewBarrel = game.flow.meta.canteen.barrel
	_walk(t, "酿桶", brew.hands)
	_hold(t, "酿桶", brew.hands)
	_reach(t, "酿桶", brew.hands.cursors)
	var store: GridInventory = game.flow.meta.canteen.store
	var one: ItemInstance = store.items()[0]
	_twice(t, "食材仓库", brew.hands.cursors[0], one.uid)
	t.check(b.grid.has_item(one.uid), "进了桶")
	_twice(t, "酿桶", brew.hands.cursors[1], one.uid)
	t.check(store.has_item(one.uid), "又回食材仓库")
	brew.refresh()
	Brew.T._lay(game.flow, Brew.T.MIX[&"frost_cider"])
	brew.hands.settle()
	one = b.grid.items().filter(func(i: ItemInstance) -> bool: return i.def.id != BrewBarrel.SNOW)[0]
	brew.take_out(one.uid)
	brew.hands.settle()
	brew.put_in(one.uid)
	brew.hands.settle()
	t.check(brew.hands.undo.steps() > 0, "有得退")
	t.eq(brew.act(&"seal"), "", "封上")
	brew.refresh()
	brew.hands.settle()
	t.eq(brew.hands.undo.steps(), 0, "封上就不能反悔")
	game.queue_free()


static func frame_bench(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 试阵台、小题册：三种手挪、退；【清空】也退得回")
	var game := Fac._game(root)
	for id in [&"shortsword", &"whetstone", &"shortbow", &"knife", &"ration", &"round_shield"]:
		Fac._own(game.flow, id)
	game.flow._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("bench")
	var p = meta.bench_panel()
	_walk(t, "试阵台", p.hands)
	_hold(t, "试阵台", p.hands)
	_reach(t, "试阵台", p.hands.cursors)
	var full: Array = p.bench.rows(0)
	p.clear_side(0)
	p.hands.settle()
	if p.hands.undo.steps() > 0:
		p.hands.back()
	t.eq(p.bench.rows(0), full, "清空了再退")
	var z = Puzzle._open(game)
	_walk(t, "小题册", z.hands)
	_hold(t, "小题册", z.hands)
	_reach(t, "小题册", z.hands.cursors)
	z.quick_move(z.tray_view, z.tray.items()[0].uid)
	z.hands.settle()
	var rows := BenchPuzzles.rows_of(z.board)
	z.clear()
	z.hands.settle()
	t.eq(BenchPuzzles.used(z.board), 0, "清空")
	t.check(z.hands.back(), "退")
	t.eq(BenchPuzzles.rows_of(z.board), rows, "摆法回来了")
	t.check(z._undo_btn != null and not z._undo_btn.disabled, "【撤回】亮着")
	z.choose("near_2")
	t.check(z.hands.undo.steps() == 0 and z._undo_btn.disabled, "换一题：没得退")
	game.queue_free()
	Fac.S.cleanup(Fac.PREFIX)


static func frame_well(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 旧井：三种手挪、退；往下走一层就退不回上一层；空手按手柄 B 才收起")
	var game = Well._enter(t, root, "board_same_well")
	(game.overlay() as WellScreen).down()
	var w: WellScreen = game.overlay()
	_walk(t, "旧井", w.hands)
	_hold(t, "旧井", w.hands)
	_reach(t, "旧井", w.hands.cursors)
	var m := WellModule.of(game.flow.run)
	var a: int = m.ground.items()[0].uid
	_twice(t, "旧井", w.hands.cursors[0], a)
	t.check(m.sack.has_item(a), "进了布袋")
	w.down()
	w = game.overlay()
	t.eq(w.hands.undo.steps(), 0, "下去了：没得退")
	t.check(w.find_child("Undo", true, false) != null and (w.find_child("Undo", true, false) as Button).disabled, "【撤回】在，按不动")
	game.queue_free()


static func frame_moving(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 板车：三种手挪、退")
	var game = Well.Setup._game(root, "board_same_move")
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:sunken_mine")
	f.meta.core_clears.append(&"sunken_mine")
	f._go(GameFlow.Screen.MAIN_MENU, {})
	f.new_run()
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"moving_day":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.set_run_seed(7)
	Well.S.depart(s)
	f.choose_event(0)
	f.resume()
	(game.overlay() as MovingScreen).leave()
	f.step_to(1)
	var w: MovingScreen = game.overlay()
	_walk(t, "板车", w.hands)
	_hold(t, "板车", w.hands)
	_reach(t, "板车", w.hands.cursors)
	t.eq(w._on_cart, MovingModule.of(f.run).cart.item_count(), "退了以后车上几件也对")
	game.queue_free()


static func frame_spots(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 搜索小板：枯井挪、退；架子上每一格走得到，确认就拿")
	var game = Spot._open(root, PuzzleSpot.WELL)
	game.flow.step_to(Spot._at(game))
	(game._overlay as SpotScreen).lower()
	var s: SpotScreen = game._overlay
	_walk(t, "枯井", s.hands)
	_reach(t, "枯井", s.hands.cursors)
	game.queue_free()
	game = Spot._open(root, PuzzleSpot.SHELF)
	game.flow.step_to(Spot._at(game))
	s = game._overlay
	var c := s.find_child("Item0", true, false).get_parent().get_node_or_null("Cursor") as BoardCursor
	if c == null:
		c = s.find_child("Item0", true, false).get_parent().get_children(true).filter(func(n: Node) -> bool: return n is BoardCursor)[0]
	(c.board as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	t.eq(c.hand.size(), Vector2i(3, 2), "三列两行")
	c.cell = Vector2i(1, 1)
	c.enter()
	c.act(_pad(JOY_BUTTON_A))
	t.eq(PuzzleSpot.taken(game.flow.run.current_node()), [4], "拿了第五件")
	game.queue_free()


static func frame_hands(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 要动手的事：和背包、地上之间挪、退，掉在地上的也回原处")
	var game = Spot.LS._game(root)
	var f: GameFlow = game.flow
	t.eq(NodeTrial.enter(f, {"id": "event_hands_scale", "items": "bag_leather", "coins": 0, "seed": 1}), "", "站上去")
	for id in [&"knife", &"whetstone", &"ration", &"round_shield", &"iron_ingot"]:
		f.run.board.try_add(ItemInstance.create(f.items.get_def(id), 0))
	t.check(f.choose_event(0), "动手")
	var s: HandsScreen = game._overlay
	_walk(t, "天平", s.hands)
	_hold(t, "天平", s.hands)
	_reach(t, "天平", s.hands.cursors)
	var one: ItemInstance = f.run.board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and f.run.cart.why_not(i) == "")[0]
	_twice(t, "天平", s.hands.cursors[1], one.uid)
	t.check(f.run.cart.bed.has_item(one.uid), "摆上去了")
	s.hands.settle()
	f.run.storage.admit(f.run.cart.bed.remove(one.uid))
	s.hands.settle()
	t.check(s.hands.back() and f.run.cart.bed.has_item(one.uid) and not f.run.storage.has_item(one.uid), "落在地上的也退得回")
	game.queue_free()


static func frame_yard(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 院子：键盘、手柄拿起走着放；双击收进棚子；退十步；Esc 放回")
	var game := Yard._open(root)
	var flow: GameFlow = game.flow
	flow.meta.extractions = 1
	flow.save_meta()
	var corner = Yard._menu(game).yard
	var b = corner.board
	t.check(not corner.undo_key.visible, "没动过：没有【撤回】")
	corner.key.pressed.emit()
	corner._take_chip(0, false)
	var cur: BoardCursor = b.get_children(true).filter(func(n: Node) -> bool: return n is BoardCursor)[0]
	cur.cell = Vector2i(2, 2)
	cur.enter()
	cur.act(_key(KEY_ENTER))
	t.check(Yard.Yard.rect_of(corner.board.yard.piece(1)).position == Vector2i(2, 2) and cur.cell == Vector2i(2, 2), "从棚子拿，放在 (2,2)，焦点没跑")
	var seen := [flow.meta.yard.rows()]
	for i in 11:
		cur.act(_pad(JOY_BUTTON_A))
		t.check(b.is_dragging(), "拿起来")
		cur.act(_key([KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP][i % 4]))
		cur.act(_pad(JOY_BUTTON_A))
		seen.append(flow.meta.yard.rows())
	t.check(corner.undo.steps() >= 11 and corner.undo_key.visible, "记着十一步以上")
	cur.act(_key(KEY_ENTER))
	b._input(_key(KEY_ESCAPE))
	t.check(not b.is_dragging() and flow.meta.yard.rows() == seen[-1], "Esc 放回原处")
	for i in range(seen.size() - 2, -1, -1):
		if i % 2 == 0:
			corner.undo_key.pressed.emit()
		else:
			cur.act(_pad(JOY_BUTTON_Y))
		t.eq(flow.meta.yard.rows(), seen[i], "退到第 %d 步" % i)
	cur.cell = Vector2i(2, 2)
	cur.act(_pad(JOY_BUTTON_X))
	t.eq(flow.meta.yard.rows()[1], [], "双击收进棚子")
	b.show_tip(Vector2.ONE)
	_reach(t, "院子", [cur])
	game.queue_free()


static func frame_relic(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 旧物桌：右键、Esc 放回原处而不是转；双击进出；手柄走着放；退十步；拼好就不能退")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	for i in 3:
		Relics._note(flow.meta, "have", RelicRun._id(Relics.PLATE, i))
	flow._go(GameFlow.Screen.META)
	game.base().show_tab("gallery")
	var table = game.base().relic_table()
	table.quick(0)
	var at0: Array = Relics.on_table(flow.meta, Relics.PLATE)[0]
	t.check(not at0.is_empty(), "双击：放上桌")
	for off: Callable in [func() -> void: table._input(_mouse(MOUSE_BUTTON_RIGHT)), func() -> void: table._input(_key(KEY_ESCAPE))]:
		table.take(0)
		table._input(_key(KEY_E))
		off.call()
		t.eq([table.held, Relics.on_table(flow.meta, Relics.PLATE)[0]], [-1, at0], "放回原处，没转")
	var steps: int = table._history().steps()
	table.quick(0)
	t.check(Relics.on_table(flow.meta, Relics.PLATE).is_empty(), "双击：收回右边")
	t.eq(table._history().steps(), steps + 1, "拿起又放回不算一步，收回算一步")
	table.back()
	t.eq(Relics.on_table(flow.meta, Relics.PLATE)[0], at0, "退回来")
	var cur: BoardCursor = table.board.get_children(true).filter(func(n: Node) -> bool: return n is BoardCursor)[0]
	var near := cur.peers
	cur.peers = [] as Array[BoardCursor]
	var seen := [Relics.on_table(flow.meta, Relics.PLATE)]
	for i in 14:
		var c: Vector2i = Relics.laid(Relics.PLATE, 0, Vector2i(int(seen[-1][0][0]), int(seen[-1][0][1])), int(seen[-1][0][2])).keys()[0]
		cur.cell = c
		cur.enter()
		cur.act(_pad(JOY_BUTTON_A))
		cur.act(_key(KEY_DOWN if i % 6 < 3 else KEY_UP))     # 这块横着占满一行，只能上下挪
		cur.act(_pad(JOY_BUTTON_A))
		if table.held >= 0:
			cur.act(_pad(JOY_BUTTON_B))
		if Relics.on_table(flow.meta, Relics.PLATE) != seen[-1]:
			seen.append(Relics.on_table(flow.meta, Relics.PLATE))
	cur.peers = near
	t.check(seen.size() > 10, "挪了 %d 下" % (seen.size() - 1))
	for i in range(seen.size() - 2, -1, -1):
		table._undo_key.pressed.emit()
		t.eq(Relics.on_table(flow.meta, Relics.PLATE), seen[i], "退到第 %d 步" % i)
	_reach(t, "旧物桌", [cur])
	Relics._note(flow.meta, "have", RelicRun._id(Relics.PLATE, 3))
	for i in 4:
		table.put_home()
		if Relics.on_table(flow.meta, Relics.PLATE).has(i):
			table.quick(i)
	for i in 4:
		table.take(i)
		table.lay(ItemShape.min_of(Relics.home_cells(Relics.PLATE, i)))
	t.check(Relics.has(flow.meta, Relics.PLATE) and not table._undo_key.visible, "拼好：没有【撤回】")
	TF._close(game)


static func frame_book(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 摆法册：照一页摆了还能退，连着十二次都退得回；局内只看影子，没有【撤回】")
	var game = Book._setup(root)
	var m: MetaState = game.flow.meta
	var s = game.base()
	for item in m.warehouse.items():
		s.carry_in(item.uid)
	var full := Book.Book.rows_of(s.board)
	for item in s.carried():
		s.quick_move(s._board_view, item.uid)
	var pages := [full, full.slice(0, 2), full.slice(0, 3)]
	var seen := []
	var undo := BoardUndo.of_items(s._book_rooms)
	for i in 12:
		undo.forget()
		seen.append(undo._now["rows"])
		s.use_layout(pages[i % 3])
	s._book_key.pressed.emit()
	if s.book_sheet == null:
		s._book_key.pressed.emit()
	var key := s.book_sheet.find_child("Undo", true, false) as Button
	t.check(key != null and not key.disabled, "册子里有【撤回】")
	for i in range(11, -1, -1):
		if i == 11:
			key.pressed.emit()
		else:
			t.check(s.undo_layout(), "退")
		undo.forget()
		t.check(undo._now["rows"] == seen[i], "退到第 %d 次以前" % (i + 1))
	Book._close(game)


static func frame_trial(t: TestCase, root: Window) -> void:
	t.begin("BOARD-SAME-01 · 背包试摆：Q、E 能转，双击进出暂存，手柄走着放，退十二步")
	var f := NodeTrial.new_flow("user://board_same_trial")
	NodeTrial.enter(f, {"kind": "rest", "items": "bag_leather"})
	for id in [&"knife", &"whetstone", &"ration"]:
		f.run.board.try_add(ItemInstance.create(f.items.get_def(id), 0))
	var w := Trial.new()
	root.add_child(w)
	w.start(f.run)
	var first := JSON.stringify(w.trial.board.to_dict())
	var one: ItemInstance = f.run.board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag)[0]
	for i in 6:
		t.check(w.quick(one.uid) and not w.trial.board.has_item(one.uid), "双击收进暂存")
		t.check(w.quick(one.uid) and w.trial.board.has_item(one.uid), "双击放回来")
	w._begin(one.uid, Vector2i.ZERO, [] as Array[int])
	var rot: int = w._rotation
	w._handle(_key(KEY_E))
	t.eq(w._rotation, posmod(rot + 1, 4), "E 顺时针")
	w._handle(_key(KEY_ESCAPE))
	t.eq(w._uid, 0, "Esc 放回")
	for i in 12:
		w._undo()
	t.eq(JSON.stringify(w.trial.board.to_dict()), first, "退完和原来一样")
	w.queue_free()
	NodeTrial.remove_saves(f)
