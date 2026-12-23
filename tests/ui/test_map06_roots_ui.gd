extends RefCounted
## MAP06-B 背包里的根须：点一格弹小牌，写格数、换几块、花多少；按【拔掉】真的拔；休息点多一个【全部拔掉】；
## 没接的屏上点根须照旧是点包。

const S := preload("res://tests/run/flow_support.gd")
const T180 := preload("res://tests/ui/test_setup_180.gd")
const T := preload("res://tests/run/test_map06_roots.gd")
const PANEL := preload("res://ui/game/inventory_panel.gd")
const PREFIX := "map06_roots_ui"


static func frame_note(t: TestCase, root: Window) -> void:
	t.begin("MAP06-B · 点根须：小牌、拔掉、全部拔掉")
	var game: Node = T180._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	var ch := f.chapter_of(&"free_mode").duplicate() as ChapterDef
	ch.root_rule = RootRule.new()
	ch.root_rule.knot_item = T.KNOT
	var rs := f.begin(ch, null, 3)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	var bag := T._clear(rs)
	var row := bag.filter(func(p: Vector2i) -> bool: return p.y == bag[0].y)
	var panel := PANEL.new()
	root.add_child(panel)
	panel.setup(rs, UiPalette.cjk_font())
	t.eq(panel.board_view.uid_at_cell(row[0]), rs.board.bag_at(row[0]), "根须格算底下的包")
	panel.enable_roots(func(at: Vector2i) -> void: f.pull_roots(at))
	var note = panel.root_note
	t.check(note != null and not note.visible, "平时收着")
	T._grow(rs, row.slice(0, 3), 6)
	_press(panel.board_view, row[1])
	t.check(note.visible and panel.board_view.root_picked.size() == 3, "点中整片")
	t.eq(note.texts(), [UiText.t("root.size") % [3, 3], UiText.t("root.gives") % [Names.of(rs.items.get_def(T.KNOT)), 1], UiText.t("root.cost") % 1] as Array[String], "写清得失")
	t.check(note.all_key == null, "要花时间时没有全部拔掉")
	_press(panel.board_view, rs.board.size - Vector2i.ONE)
	t.check(not note.visible and panel.board_view.root_picked.is_empty(), "点别处收起")
	_press(panel.board_view, row[1])
	note.pull_key.pressed.emit()
	t.check(rs.board.root_cells().is_empty() and not note.visible and bool(f.last_roots["ok"]), "拔掉")
	rs.current_node().type = &"rest"
	T._grow(rs, [bag[0], bag[-1]], 0)
	_press(panel.board_view, bag[0])
	t.check(note.all_key != null and note.texts().has(UiText.t("root.free")), "休息点：不花倒计时，能全拔")
	note.all_key.pressed.emit()
	t.check(rs.board.root_cells().is_empty(), "全拔掉了")
	panel.queue_free()
	game.queue_free()
	S.cleanup(PREFIX)


static func _press(v: InventoryView, c: Vector2i) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = v.cell_origin_px(c) + Vector2.ONE * v.cell_px * 0.5
	v._gui_input(e)
