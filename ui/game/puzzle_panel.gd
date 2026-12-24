## PUZZLE-01：后勤「小题册」页（题目和规则在 [BenchPuzzles]）。左边是册子，中间摆，右边是样品和木桩。
## 棋盘和样品都是现造的，仓库那边一件不动；摆到一半的样子记在存档里，离开这一页或开打时写盘
extends HBoxContainer

signal said(text: String, warn: bool)
signal gifted(def: ItemDef)

const BOOK_W := 330.0
const BOARD_BOX := Vector2(420, 400)
const CELL_MAX := 76.0
const TRAY := Vector2i(6, 7)
const TRAY_CELL := 44.0
const FOE_CELL := 40.0
const PAGE_KEY := Vector2(54, 44)
const LINE_W := 420.0

var flow: GameFlow = null
var font: Font = null
var puzzle: Dictionary = {}
var board: GridInventory = null
var tray: GridInventory = null
var drag: DragLayer = null
var board_view: InventoryView = null
var tray_view: InventoryView = null
var go_btn: Button = null
var replay_btn: Button = null
## 上一场的结果（[method BenchPuzzles.fight]；空 = 还没打，或者打完又动过）
var last: Dictionary = {}
var _book: VBoxContainer
var _prompt: Label
var _goal: Label
var _board_host: CenterContainer
var _tray_host: CenterContainer
var _foe_host: HFlowContainer
var _me: Label
var _lines: VBoxContainer
var _dirty := false
var _undo_btn: Button = null
var hands: BoardHands = null
var _moved := false


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	name = "PuzzlePanel"
	UiTheme.spacing(self, 20)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var book := StoneKit.slate(16)
	book.name = "Book"
	book.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(book)
	_book = UiTheme.vbox(12)
	_book.custom_minimum_size.x = BOOK_W
	book.add_child(_book)
	add_child(_build_middle())
	add_child(_build_right())
	drag = DragLayer.new()     # 自己一层，和试阵台一样：样品碰不到营地里真的东西
	drag.label_font = font
	drag.top_level = true
	drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool: return not inst.is_pinned() and (target == board or target == tray)
	drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _touch())
	add_child(drag)
	drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_save())
	_wipe()
	resync()


func _exit_tree() -> void:
	_save()
	_wipe()


## 回放只留到离开这一页所在的屏
func _wipe() -> void:
	if flow != null and flow.puzzle_dir() != "":
		RunReplays.wipe(flow.puzzle_dir())


func _save() -> void:
	if _dirty and flow != null and flow.meta != null:
		_dirty = false
		flow.save_meta()


func _build_middle() -> Control:
	var card := StoneKit.slate(16)
	card.name = "Table"
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var col := UiTheme.vbox(10)
	card.add_child(col)
	_prompt = _line(20, StoneKit.TEXT)
	_prompt.name = "Prompt"
	col.add_child(_prompt)
	_goal = _line(18, StoneKit.GOLD)
	_goal.name = "Goal"
	col.add_child(_goal)
	_board_host = _host("BoardHost", BOARD_BOX)
	col.add_child(_board_host)
	_me = _line(15, StoneKit.DIM)
	_me.name = "Me"
	col.add_child(_me)
	var keys := UiTheme.hbox(10)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	go_btn = UiTheme.make_stone_button(UiText.t("puzzle.go"), go, true, Vector2(150, 48), 20)
	go_btn.name = "Go"
	keys.add_child(go_btn)
	for row in [["Clear", "bench.clear", clear], ["Replay", "bench.replay", open_replay]]:
		var b := UiTheme.make_stone_button(UiText.t(row[1]), row[2], false, Vector2(120, 48), 16)
		b.name = row[0]
		keys.add_child(b)
	replay_btn = keys.get_node("Replay")
	_undo_btn = UiTheme.make_stone_button(UiText.t("board.undo"), func() -> void: hands.back(), false, Vector2(100, 48), 16)
	keys.add_child(_undo_btn)
	keys.move_child(_undo_btn, 1)
	_lines = UiTheme.vbox(3)
	_lines.name = "Result"
	_lines.custom_minimum_size.y = 78
	col.add_child(_lines)
	return card


func _build_right() -> Control:
	var col := UiTheme.vbox(16)
	var foe := StoneKit.slate(16)
	foe.name = "Foe"
	col.add_child(foe)
	_foe_host = UiTheme.hflow(12)     # 拿着武器的木桩：武器另起一行，大字和英文也不把页撑宽
	_foe_host.custom_minimum_size.x = TRAY.x * TRAY_CELL + 20.0
	foe.add_child(_foe_host)
	var card := StoneKit.slate(16)
	card.name = "Samples"
	col.add_child(card)
	var inner := UiTheme.vbox(8)
	card.add_child(inner)
	inner.add_child(StoneKit.head(UiText.t("puzzle.samples")))
	_tray_host = _host("TrayHost", Vector2(TRAY) * TRAY_CELL + Vector2(20, 20))
	inner.add_child(_tray_host)
	return col


func _host(p_name: String, box: Vector2) -> CenterContainer:
	var host := CenterContainer.new()
	host.name = p_name
	host.custom_minimum_size = box
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return host


func _line(size_px: int, color: Color) -> Label:
	var l := UiTheme.make_label("", size_px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = LINE_W
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


#region 册子
## 翻到这一页：头一回翻开停在第一道没做成的
func resync() -> void:
	if flow == null or flow.meta == null or drag.is_dragging():
		return
	if puzzle.is_empty():
		var left := BenchPuzzles.all().filter(func(p: Dictionary) -> bool:
			return BenchPuzzles.group_open(flow.meta, p["group"]) and BenchPuzzles.stars(flow.meta, p["id"]) == 0)
		choose(left[0]["id"] if not left.is_empty() else BenchPuzzles.all()[0]["id"])
	else:
		_fill_book()


func _fill_book() -> void:
	UiTheme.clear_children(_book)
	for g: Dictionary in BenchPuzzles.groups():
		var open := BenchPuzzles.group_open(flow.meta, g["id"])
		var col := UiTheme.vbox(6)
		col.name = g["id"]
		_book.add_child(col)
		col.add_child(StoneKit.head(BenchPuzzles.words(g["name"])))
		if not open:
			var why := UiTheme.make_label(UiText.t("puzzle.locked"), 15, StoneKit.DIM)
			why.name = "Locked"
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			why.custom_minimum_size.x = BOOK_W
			col.add_child(why)
			continue
		var row := UiTheme.hbox(12)
		col.add_child(row)
		var n := 0
		for p: Dictionary in BenchPuzzles.in_group(g["id"]):
			n += 1
			var cell := UiTheme.vbox(3)
			cell.name = p["id"]
			row.add_child(cell)
			var b := UiTheme.make_stone_button(str(n), choose.bind(p["id"]), false, PAGE_KEY, 18)
			b.name = "Key"
			b.toggle_mode = true
			b.set_pressed_no_signal(p["id"] == puzzle.get("id", ""))
			cell.add_child(b)
			cell.add_child(StarPair.make(BenchPuzzles.stars(flow.meta, p["id"])))


func choose(id: String) -> void:
	var p := BenchPuzzles.find(id)
	if p.is_empty() or not BenchPuzzles.group_open(flow.meta, p["group"]) or drag.is_dragging():
		return
	_save()
	puzzle = p
	last = {}
	_prompt.text = BenchPuzzles.words(p["text"])
	_goal.text = UiText.t("puzzle.beat" if p["goal"] == BenchPuzzles.BEAT else "puzzle.hold") % TextTemplate.num(p["seconds"])
	var me: Dictionary = p["me"]
	_me.text = UiText.t("puzzle.me") % [TextTemplate.num(me["hp"]), TextTemplate.num(me.get("stamina", BenchPuzzles.STAMINA)), TextTemplate.num(me.get("regen", BenchPuzzles.REGEN))]
	_fill_foe()
	_deal(BenchPuzzles.kept(flow.meta, id))
	hands.settle()
	hands.undo.forget()     # 换了一题，上一题的步数不算
	_fill_book()


## 木桩：多少生命、拿着什么
func _fill_foe() -> void:
	UiTheme.clear_children(_foe_host)
	_foe_host.add_child(BenchDummy.make(BenchPuzzles.all_done(flow.meta)))
	var col := UiTheme.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_foe_host.add_child(col)
	col.add_child(UiTheme.make_label(UiText.t("puzzle.dummy"), 18, StoneKit.TEXT))
	if puzzle["goal"] == BenchPuzzles.BEAT:
		var hp := UiTheme.make_label(UiText.t("puzzle.hp") % TextTemplate.num(puzzle["foe"]["hp"]), 18, StoneKit.GOLD)
		hp.name = "Hp"
		col.add_child(hp)
	if not (puzzle["foe"].get("items", []) as Array).is_empty():
		var v := InventoryView.make(BenchPuzzles.foe_board(puzzle, flow.items), font, true)
		v.name = "FoeBoard"
		v.cell_px = FOE_CELL
		_foe_host.add_child(v)
		BoardFrame.wrap(v, "", true)
#endregion


#region 摆
## 按 [param rows] 摆好棋盘，剩下的放进样品盘，两块视图重造
func _deal(rows: Array) -> void:
	for v in [board_view, tray_view]:
		if v != null:
			drag.unregister_view(v)
	board = BenchPuzzles.laid(puzzle, rows, flow.items)
	tray = GridInventory.new(TRAY, 2)
	for inst in BenchPuzzles.samples(puzzle, flow.items):
		if inst != null and not board.has_item(inst.uid):
			tray.try_add(inst, true)
	board_view = _view(_board_host, board, minf(CELL_MAX, floorf(minf(BOARD_BOX.x / board.size.x, BOARD_BOX.y / board.size.y))))
	tray_view = _view(_tray_host, tray, TRAY_CELL)
	if hands == null:
		hands = BoardHands.on(self, drag, [board_view, tray_view], func() -> Array: return [[board, tray]])
		hands.bind_key(_undo_btn)
	else:
		hands.rewire([board_view, tray_view])
	_sync()


func _view(host: Control, grid: GridInventory, cell: float) -> InventoryView:
	UiTheme.clear_children(host)
	var v := InventoryView.make(grid, font, true)
	v.name = "Board"
	v.cell_px = cell
	host.add_child(v)
	BoardFrame.wrap(v, "", true)
	drag.register_view(v)
	v.item_double_clicked.connect(quick_move)
	grid.changed.connect(_on_changed)
	return v


func _on_changed() -> void:
	if not _moved and not drag.is_dragging():
		_moved = true
		_touch.call_deferred()


## 摆法变了：记下来，上一场的结果作废
func _touch() -> void:
	_moved = false
	if flow == null or flow.meta == null or puzzle.is_empty() or drag.is_dragging():
		return
	if BenchPuzzles.keep(flow.meta, puzzle["id"], BenchPuzzles.rows_of(board)):
		_dirty = true
		last = {}
	_sync()


## 双击：样品上棋盘，棋盘上的回样品盘
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container()
	var inst := from.get_item(uid)
	if inst == null or inst.is_pinned():
		return false
	var ok := InventoryService.transfer_auto(from, uid, tray if from == board else board)
	if not ok and from == tray:
		said.emit(UiText.t("setup.no_room_bag") % Names.of(inst.def), true)
	return ok


func clear() -> void:
	_deal([])
	_touch()
#endregion


#region 打
func go() -> void:
	if drag.is_dragging() or BenchPuzzles.used(board) == 0:
		return
	_touch()
	last = BenchPuzzles.fight(puzzle, board, flow.items)
	var dir := flow.puzzle_dir()
	if dir != "":
		RunReplays.wipe(dir)
		var info := {"step": 0, "node": 0, "type": "battle", "won": last["ok"], "character": "", "enemy_content": {"puzzle": puzzle["id"]}}
		RunReplays.append(dir, last["result"], info, last["player"], last["enemy"], flow.items)
	if last["ok"]:
		_dirty = false     # 记星那一下连摆法一起存了
		var got := flow.settle_puzzle(puzzle, BenchPuzzles.used(board))
		_fill_book()
		if got["hat"]:
			_fill_foe()
			said.emit(UiText.t("puzzle.hat"), false)
		if got["def"] != null:
			gifted.emit(got["def"])
	else:
		_save()
	_sync()


func open_replay() -> void:
	if not last.is_empty() and ReplayBookScreen.opener.is_valid():
		ReplayBookScreen.opener.call("", flow.puzzle_dir())


func _sync() -> void:
	go_btn.disabled = BenchPuzzles.used(board) == 0
	replay_btn.disabled = last.is_empty() or flow.puzzle_dir() == ""
	UiTheme.clear_children(_lines)
	if last.is_empty():
		return
	var how := UiText.t("puzzle.stood") % TextTemplate.num(last["seconds"])
	if puzzle["goal"] == BenchPuzzles.BEAT:
		how = UiText.t("puzzle.dealt") % [TextTemplate.num(BenchPuzzles.dealt(last)), TextTemplate.num(puzzle["foe"]["hp"])]
	_lines.add_child(StoneKit.row(UiText.t("puzzle.done" if last["ok"] else "puzzle.not_yet"), how, StoneKit.GOLD, 21))
	if last["ok"]:
		var row := StoneKit.row(UiText.t("puzzle.count") % [BenchPuzzles.used(board), int(puzzle["par"])], "", StoneKit.GOLD, 18)
		row.add_child(StarPair.make(BenchPuzzles.stars(flow.meta, puzzle["id"])))
		_lines.add_child(row)
#endregion
