## BOOK-01 摆法册（docs/plans/2026-12-24-layout-book.md）：一页一条，点一页就用；能记下现在的摆法、改名、删掉。
## 备战页和局内背包共用，点了一页做什么由打开它的那一屏定（[signal chosen]）
class_name LayoutBookSheet
extends ColorRect

signal chosen(rows: Array)
signal closed()
## 按了【撤回】：退回点上一页以前的摆法
signal undone()

const Book := preload("res://core/meta/layout_book.gd")
const WIDTH := 560.0
const LIST_MAX_H := 460.0
const ROW_H := 48.0
const SMALL_KEY := Vector2(64, 34)

var flow: GameFlow = null
var board: GridInventory = null
var who: CharacterDef = null
## 每一页那颗键写什么：备战页「照着摆」，局内「看影子」
var use_text := ""
var add_key: ScrollKey = null
var steps := -1
var _renaming := -1
var _scroll: ScrollContainer = null
var _list: VBoxContainer = null
var _note: Label = null


## [param p_undo] = 还能退几步；负数是这里不动真东西（局内只看影子），没有【撤回】
static func open(host: Control, p_flow: GameFlow, p_board: GridInventory, p_who: CharacterDef, p_use: String, p_undo: int = -1) -> LayoutBookSheet:
	var s := LayoutBookSheet.new()
	s.steps = p_undo
	s.flow = p_flow
	s.board = p_board
	s.who = p_who
	s.use_text = p_use
	s.name = "LayoutBookSheet"
	s.color = NoticeModal.SHADE
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.z_index = 30
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(s)
	s._build()
	return s


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := OverlayFrame.new(16)
	frame.set_title(UiText.t("book.title"))
	center.add_child(frame)
	var col := UiTheme.vbox(16)
	frame.content.add_child(col)
	_scroll = UiTheme.vscroll()
	_scroll.custom_minimum_size.x = WIDTH
	col.add_child(_scroll)
	_list = UiTheme.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_note = UiTheme.make_wrapped(UiText.t("vault.failed"), 16, UiPalette.WARN_ON_DARK, WIDTH)
	_note.name = "Failed"
	_note.visible = false
	col.add_child(_note)
	var keys := UiTheme.hbox(20)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	add_key = ScrollKey.primary("", add)
	add_key.name = "Add"
	keys.add_child(add_key)
	if steps >= 0:
		var back := ScrollKey.make(UiText.t("board.undo"), func() -> void:
			close()
			undone.emit())
		back.name = "Undo"
		back.disabled = steps == 0
		keys.add_child(back)
	var shut := ScrollKey.make(UiText.t("book.close"), close)
	shut.name = "Close"
	keys.add_child(shut)
	fill()
	ModalFocus.open(self)


func fill() -> void:
	var book: Book = flow.meta.layout_book
	UiTheme.clear_children(_list)
	if not book.won.is_empty():
		_list.add_child(_row(-1, UiText.t("book.won"), book.won["rows"]))
	for i in book.pages.size():
		_list.add_child(_row(i, book.pages[i]["name"], book.pages[i]["rows"]))
	_scroll.visible = _list.get_child_count() > 0
	add_key.text = UiText.t("book.add") % [book.pages.size(), Book.PAGES]
	add_key.disabled = book.pages.size() >= Book.PAGES or Book.rows_of(board).is_empty()
	_fit.call_deferred()


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(LIST_MAX_H, _list.get_combined_minimum_size().y)


## [param i] = -1 是「上次赢的」：只能用，不能改名、删掉
func _row(i: int, title: String, rows: Array) -> Control:
	var strip := StoneKit.strip([16, 6, 8, 6])
	strip.name = "Page%d" % i if i >= 0 else "Won"
	strip.custom_minimum_size.y = ROW_H
	if i >= 0 and _renaming == i:
		var edit := LineEdit.new()
		edit.name = "NameEdit"
		edit.text = title
		edit.max_length = Book.NAME_MAX
		edit.text_submitted.connect(func(t: String) -> void: rename(i, t))
		edit.focus_exited.connect(func() -> void: rename(i, edit.text))
		strip.add_child(edit)
		edit.tree_entered.connect(edit.grab_focus, CONNECT_DEFERRED)
		return strip
	var line := UiTheme.hbox(8)
	strip.add_child(line)
	var name_ := UiTheme.make_label(title, 18, UiTheme.STONE_INK)
	name_.name = "Title"
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_)
	if i >= 0:
		_key(line, "Rename", UiText.t("canteen.menu_rename"), start_rename.bind(i))
		_key(line, "Delete", UiText.t("canteen.menu_delete"), remove.bind(i))
	_key(line, "Use", use_text, use.bind(rows), true)
	return strip


func _key(line: Control, key: String, text: String, handler: Callable, main: bool = false) -> void:
	var b := UiTheme.make_stone_button(text, handler, main, SMALL_KEY, 14)
	b.name = key
	line.add_child(b)


func use(rows: Array) -> void:
	close()
	chosen.emit(rows)


func add() -> void:
	_told(flow.book_add(board, who) >= 0)


func remove(i: int) -> void:
	_told(flow.book_remove(i))


func start_rename(i: int) -> void:
	_renaming = i
	fill.call_deferred()


func rename(i: int, text: String) -> void:
	if _renaming != i:
		return
	_renaming = -1
	var clean := text.strip_edges()
	_told(clean == "" or clean == flow.meta.layout_book.pages[i]["name"] or flow.book_rename(i, text))


func _told(ok: bool) -> void:
	_note.visible = not ok     # 没存上：册子还是原来那样
	fill.call_deferred()


func close() -> void:
	if is_queued_for_deletion():
		return
	_renaming = -1
	ModalFocus.close(self)
	queue_free()
	closed.emit()
