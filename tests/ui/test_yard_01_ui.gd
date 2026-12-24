## YARD-01：主界面上的院子 —— 没存档不画；摆好的读档、换语言、改窗口大小都在原处；拖、转、收；动静演一遍记进图鉴
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Yard := preload("res://core/meta/yard.gd")
const Board := preload("res://ui/game/yard_board.gd")
const PREFIX := "yard_01_ui"
const SLOTS := "user://test_yard_01_slots"


static func _open(root: Window) -> Node:
	UiText.lang = "zh"
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	game.flow.slots = SaveSlots.new(SLOTS)
	game.flow.slots.remove(1)
	game.flow.use_slot(1)
	return game


static func _menu(game: Node) -> Node:
	game.flow.show_meta()
	game.flow.to_main_menu()
	return game.base()


static func _press(b: Board, px: Vector2, down: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = px
	b._gui_input(e)


static func _drag(b: Board, from: Vector2, to: Vector2) -> void:
	_press(b, from, true)
	b.drag_to(to)
	_press(b, to, false)


static func frame_yard(t: TestCase, root: Window) -> void:
	t.begin("YARD-01 · 主界面：没存档没有院子；有了就画，框和格线都在；拖进来、挪、转、拖出去；换语言和窗口大小都在原处")
	var game := _open(root)
	var flow: GameFlow = game.flow
	t.is_null(game.base().yard, "没存档")
	flow.meta.extractions = 1
	flow.save_meta()
	var corner = _menu(game).yard
	var b: Board = corner.board
	t.check(b.get_parent() is BoardFrame and not corner.shed.visible, "有框，棚子收着")
	corner.key.pressed.emit()
	t.eq(corner._chips.get_child_count(), 3, "棚子里：两只木桶、一条长凳")
	var chip: Control = corner._chips.get_child(2)
	t.eq([chip.tooltip_text, corner._chips.get_child(0).tooltip_text], ["长凳", "木桶"], "名字")
	corner.put(flow.meta.yard.piece(chip.get_meta("piece")))
	t.eq([corner._chips.get_child_count(), Yard.rect_of(flow.meta.yard.piece(3))], [2, Rect2i(0, 0, 3, 1)], "点一下自己找地方")
	var c := b.cell
	_drag(b, Vector2(0.5, 0.5) * c, Vector2(4.5, 2.5) * c)
	t.eq(Yard.rect_of(flow.meta.yard.piece(3)), Rect2i(4, 2, 3, 1), "拖着挪")
	_press(b, Vector2(4.5, 2.5) * c, true, MOUSE_BUTTON_RIGHT)
	t.eq(Yard.rect_of(flow.meta.yard.piece(3)), Rect2i(4, 2, 1, 3), "右键转")
	corner._chip_input(_button(true), flow.meta.yard.piece(1), corner._chips.get_child(0))
	b.drag_to(Vector2(1.5, 1.5) * c)
	b.drop()
	t.eq(Yard.rect_of(flow.meta.yard.piece(1)), Rect2i(1, 1, 1, 1), "从棚子里拖进来")
	var kept := flow.meta.yard.to_dict()
	var menu = game.base()
	menu.toggle_language()
	menu = game.base()
	t.eq([UiText.lang, menu.yard.board.yard.to_dict()], ["en", kept], "换了语言，还在原处")
	menu.toggle_language()
	for wide: Vector2 in [Vector2(1280, 720), Vector2(1600, 1000), Vector2(2560, 1080)]:
		menu = game.base()
		menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
		menu.size = wide
		menu._layout()
		var box := Rect2(menu.yard.position, menu.yard.size)
		t.check(Rect2(Vector2.ZERO, wide).encloses(box) and menu.yard.board.yard.to_dict() == kept, "%s：整块在屏里（%s）" % [wide, box])
		var left: VBoxContainer = menu.column()
		t.check(not box.intersects(Rect2(left.position, left.size * left.scale)), "%s：不压菜单" % wide)
	flow.use_slot(1)
	t.eq(flow.meta.yard.to_dict(), kept, "读档还在原处")
	b = _menu(game).yard.board
	_drag(b, Vector2(1.5, 1.5) * b.cell, Vector2(-3, 1) * b.cell)
	t.check(not Yard.placed(flow.meta.yard.piece(1)), "拖到外面：收进棚子")
	_done(game)


static func _button(down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	return e


static func _done(game: Node) -> void:
	game.flow.slots.remove(1)
	game.queue_free()
	UiText.lang = "zh"
	Support.cleanup(PREFIX)


static func frame_happenings(t: TestCase, root: Window) -> void:
	t.begin("YARD-01 · 八种动静在主界面上各演一次，头一回存进图鉴；再演不重复记；拖着时不演；图鉴里一行一样，没见过不列")
	var game := _open(root)
	var flow: GameFlow = game.flow
	flow.save_meta()
	flow.show_meta()
	game.base().show_tab("codex")
	t.check(not (game.base()._codex_filter_btns["yard"] as Button).visible, "一样没见过：不列")
	var y := flow.meta.yard
	for kind: String in Yard.PIECES:
		if not y.has(kind):
			y._add(kind)
	var b: Board = _menu(game).yard.board
	var order: Array[String] = [Yard.SWEEP]
	order.append_array(Yard.PAIRS.keys())
	order.append(Yard.WIND)
	for id in order:
		for p in flow.meta.yard.pieces:
			p["at"] = []
		if id != Yard.SWEEP:
			var pair: Array = Yard.PAIRS.get(id, [Yard.FLAG])
			var first: Dictionary = flow.meta.yard.pieces.filter(func(p: Dictionary) -> bool: return p["kind"] == pair[0])[0]
			flow.yard_put(first["id"], Vector2i(0, 0))
			if pair.size() > 1:
				var second: Dictionary = flow.meta.yard.pieces.filter(func(p: Dictionary) -> bool: return p["kind"] == pair[1])[0]
				flow.yard_put(second["id"], Vector2i(0, Yard.size_of(pair[0], 0).y))
		b.refresh(flow.meta.yard)
		b._process(Board.FIRST - 0.5)
		t.check(b.playing.is_empty(), "%s：还没到时候" % id)
		b._process(1.0)
		t.eq([b.playing.get("id", ""), flow.meta.yard.seen.has(id)], [id, true], "%s：演了，记下了" % id)
		b._process(Board.LASTS + 0.1)
		t.check(b.playing.is_empty(), "%s：演完收掉" % id)
	t.eq(flow.meta.yard.seen, order, "八种各一次，按先后")
	b._process(Board.GAP + 1.0)
	t.eq([b.playing.get("id", ""), flow.meta.yard.seen.size()], [Yard.WIND, 8], "再演一遍不重复记")
	flow.use_slot(1)
	t.eq(flow.meta.yard.seen, order, "读档还在")
	flow.show_meta()
	var meta = game.base()
	meta.show_tab("codex")
	t.check((meta._codex_filter_btns["yard"] as Button).visible, "见过了：列出来")
	meta.show_codex_filter("yard")
	t.eq(meta._yard_page._list.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text), order.map(func(id: String) -> String: return UiText.t("yard.see_" + id)), "八行")
	_done(game)


static func frame_chair(t: TestCase, root: Window) -> void:
	t.begin("PAGES-03 · 四页日志齐了：棚子旁边有把椅子；坐一下，演一个走远的背影，椅子进棚子，不记进院子的动静")
	var game := _open(root)
	var flow: GameFlow = game.flow
	flow.meta.extractions = 1
	flow.save_meta()
	t.is_null(_menu(game).yard.chair, "没齐：没有")
	for page: StringName in LogPages.PAGES.values() + LogPages.LATER.values() + LogPages.SIDE.values():
		flow.meta.set_flag(page, LogPages.READ)
	flow.meta.set_flag(LogPages.GIVEN)
	flow.meta.set_flag(LogPages.MENDED)
	var corner = _menu(game).yard
	t.eq([corner.chair.tooltip_text, corner.chair.get_parent() == corner.key.get_parent()], ["旧椅子", true], "在棚子旁边")
	corner.key.pressed.emit()
	var had: int = corner._chips.get_child_count()
	corner.chair.gui_input.emit(_button(true))
	t.is_null(corner.chair, "坐过就不在门口了")
	t.eq([corner.board.playing.get("id"), corner._chips.get_child_count(), flow.meta.yard.has(Yard.CHAIR)], [Board.LEAVING, had + 1, true], "演背影，棚子里多一样")
	t.check(not flow.meta.yard.seen.has(Board.LEAVING), "不算院子的动静")
	corner.board._process(Board.LASTS + 0.1)
	t.check(corner.board.playing.is_empty(), "演完收场")
	t.is_null(_menu(game).yard.chair, "再回来也没有第二把")
	game.queue_free()
	Support.cleanup(PREFIX)
