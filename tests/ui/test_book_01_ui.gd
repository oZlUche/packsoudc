## BOOK-01 界面：备战页记一页、点一页摆好、缺的留影子；改名、删、没存上；局内只看影子不动东西；点击数前后
extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Trip := preload("res://tests/ui/test_steward_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Book := preload("res://core/meta/layout_book.gd")
const PREFIX := "book1ui"
const KIT: Array[StringName] = [&"knife", &"whetstone", &"ration", &"round_shield"]


static func _setup(root: Window, tech := true) -> Node:
	var game = Fixture._game(root, PREFIX, false)
	var m: MetaState = game.flow.meta
	m.tech_levels["warehouse"] = 1 if tech else 0
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	for item in m.warehouse.items():
		m.warehouse.remove(item.uid)
	m.grant(KIT.map(func(id: StringName) -> ItemDef: return game.flow.items.get_def(id)))
	s.show_page(1)
	return game


static func _close(game: Node) -> void:
	game.free()
	Support.cleanup(PREFIX)


static func _press(sheet: LayoutBookSheet, row: String, key: String) -> void:
	(sheet._list.get_node(row).find_child(key, true, false) as Button).pressed.emit()


static func frame_pack(t: TestCase, root: Window) -> void:
	t.begin("BOOK-01 · 备战页：没研究仓库没有这颗键；记一页，收走，两下摆回原样")
	var game = _setup(root, false)
	t.check(not game.base()._book_key.visible, "没研究：没有")
	_close(game)
	game = _setup(root)
	var m: MetaState = game.flow.meta
	var s = game.base()
	t.check(s._book_key.visible, "仓库Ⅰ以后有")
	var clicks := 0
	for item in m.warehouse.items():
		s.carry_in(item.uid)
		clicks += 2     # 双击一件
	t.eq(s.carried().size(), KIT.size(), "一件件带上")
	var rows := Book.rows_of(s.board)
	s._book_key.pressed.emit()
	s.book_sheet.add()
	t.eq([m.layout_book.pages.size(), m.layout_book.pages[0]["name"]], [1, Names.of(s.character()) + " 1"], "记下，默认角色名加数字")
	t.check(MetaSave.read(game.flow.items, game.flow.meta_path, game.flow.meta_rules).layout_book.pages.size() == 1, "存上了")
	t.check(s.escape() and s.book_sheet == null, "Esc 合上册子，不退页")
	s._restore_pending()
	for item in s.carried():
		s.quick_move(s._board_view, item.uid)
	t.eq([s.carried().size(), m.warehouse.items().size()], [0, KIT.size()], "都收回仓库")
	s._book_key.pressed.emit()
	s.book_sheet.fill()
	_press(s.book_sheet, "Page0", "Use")
	t.eq(Book.rows_of(s.board), rows, "两下摆回原样")
	t.check(clicks >= 2 * 2, "点击数：一件件带 %d 下，照册子 2 下" % clicks)
	t.check(s._board_view.ghost_rows.is_empty() and not s._book_key.button_pressed, "不缺：没有影子")
	t.check(m.warehouse.items().is_empty(), "仓库里的都拿出来了，没有多")
	_close(game)


static func frame_ghosts(t: TestCase, root: Window) -> void:
	t.begin("BOOK-01 · 缺一件：影子留在原位、说明缺什么；补上就没了；再点一下收起")
	var game = _setup(root)
	var m: MetaState = game.flow.meta
	var s = game.base()
	for item in m.warehouse.items():
		s.carry_in(item.uid)
	game.flow.book_add(s.board, s.character())
	var stone: ItemInstance = s.carried().filter(func(i: ItemInstance) -> bool: return i.def.id == &"whetstone")[0]
	var at := stone.origin
	s.board.remove(stone.uid)
	s.use_layout(m.layout_book.pages[0]["rows"])
	var view: InventoryView = s._board_view
	t.eq([view.ghost_rows.size(), view.ghost_rows[0]["id"], s._book_key.button_pressed], [1, "whetstone", true], "只剩磨刀石的影子，键亮着")
	t.eq(s._missing_text({"row": view.ghost_rows[0], "why": RepeatTrip.GONE}), "%s（%s）" % [Names.of(stone.def), "没有了"], "写着缺什么")
	view._light_ghosts(&"whetstone")
	t.eq(view.ghost_held, &"whetstone", "拿起同一种：那一格亮")
	view._light_ghosts(&"")
	t.eq(Book.gaps(s.board, view.ghost_rows).size(), 1, "还缺")
	s.board.place(stone, at, stone.rotation)
	t.eq(Book.gaps(s.board, view.ghost_rows).size(), 0, "放上去，影子没了")
	s._book_key.pressed.emit()
	t.check(view.ghost_rows.is_empty() and s.book_sheet == null and not s._book_key.button_pressed, "再点一下：收起")
	_close(game)


static func frame_pending(t: TestCase, root: Window) -> void:
	t.begin("BOOK-01 · 换一页：预设送的、章节补给还在，不会记成仓库的，也不会变多")
	var game = _setup(root)
	var m: MetaState = game.flow.meta
	var s = game.base()
	s.carry_in(Trip.first(m, &"knife").uid)
	game.flow.book_add(s.board, s.character())
	s.quick_move(s._board_view, s.carried()[0].uid)
	s.carry_in(Trip.first(m, &"round_shield").uid)
	var gifts: int = s._preset_uids.size()
	for n in 3:
		s.use_layout(m.layout_book.pages[0]["rows"])
		t.eq([Trip.carried_ids(s), m.warehouse.items().size(), s._preset_uids.size()], [["knife"], KIT.size() - 1, gifts], "第 %d 次" % (n + 1))
	_close(game)


static func frame_edit(t: TestCase, root: Window) -> void:
	t.begin("BOOK-01 · 改名、删；「上次赢的」只能用；没存上就照旧并说一声")
	var game = _setup(root)
	var f: GameFlow = game.flow
	var s = game.base()
	f.book_add(s.board, s.character())
	f.meta.layout_book.note_won(Book.rows_of(s.board))
	s.toggle_book()
	var sheet: LayoutBookSheet = s.book_sheet
	t.check(sheet._list.get_node("Won").find_child("Delete", true, false) == null, "「上次赢的」没有改名、删除")
	sheet._renaming = 0
	sheet.fill()
	var edit := sheet._list.get_node("Page0/NameEdit") as LineEdit
	t.check(edit != null, "改名框")
	edit.text_submitted.emit("开荒")
	t.eq(f.meta.layout_book.pages[0]["name"], "开荒", "改好了")
	var block := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(block)
	sheet.remove(0)
	t.check(f.meta.layout_book.pages.size() == 1 and sheet._note.visible, "没存上：还在，写着没存上")
	DirAccess.remove_absolute(block)
	sheet.remove(0)
	t.check(f.meta.layout_book.pages.is_empty() and not sheet._note.visible, "删掉了")
	sheet.close()
	_close(game)


static func frame_run(t: TestCase, root: Window) -> void:
	t.begin("BOOK-01 · 局内：点一页只看影子，东西一件不动；能记；关掉背包影子就没了")
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(Fixture.GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var f: GameFlow = game.flow
	f.meta.tech_levels["warehouse"] = 1
	t.eq(NodeTrial.enter(f, {"kind": "rest", "items": "knife,ration"}), "", "进得去")
	var s = game.overlay()
	s.toggle_bag()
	var win: BagWindow = null
	for c: Node in s._bag.get_children():
		if c is BagWindow:
			win = c
	t.check(win.book_chip != null, "背包窗有摆法册")
	win.book_chip.pressed.emit()
	win.book_sheet.add()
	t.eq(f.meta.layout_book.pages.size(), 1, "局内也能记")
	var knife: ItemInstance = f.run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"knife")[0]
	f.run.board.remove(knife.uid)
	var before := Book.rows_of(f.run.board)
	win.book_sheet.fill()
	_press(win.book_sheet, "Page0", "Use")
	var view: InventoryView = win.panel.board_view
	t.eq([Book.rows_of(f.run.board), Book.gaps(f.run.board, view.ghost_rows).size()], [before, 1], "只有影子，一件没动")
	win.book_chip.pressed.emit()
	t.check(view.ghost_rows.is_empty(), "再点一下收起")
	win.book_chip.pressed.emit()
	t.check(win.book_sheet != null and s.escape() and s.bag_open() and win.book_sheet == null, "Esc 先合册子，背包还开着")
	view.show_ghosts(before, f.items)
	s.toggle_bag()
	s.toggle_bag()
	win = s._bag.get_children().filter(func(c: Node) -> bool: return c is BagWindow)[0]
	t.check(win.panel.board_view.ghost_rows.is_empty(), "重开背包：影子没了")
	NodeTrial.leave(f)
	_close(game)
