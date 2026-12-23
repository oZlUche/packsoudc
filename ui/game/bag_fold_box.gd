## TECH-FOLD-01 折角：开局整理背包时盖在页面上的一块 —— 照着现在的棋盘摆一份样子，点一个角、再点一格外侧，看好了才确认。
##
## 样子是棋盘的副本（[method GridInventory.layout_copy]），真棋盘到 [method confirm] 才动；能不能折、放不下的原因都问 [BagFold]
class_name BagFoldBox
extends Control

signal closed

const CELL_MAX := 60.0
const RING := Color("e0b040")
const FREE := Color(0.36, 0.72, 0.36, 0.55)
const TAKEN := Color(0.72, 0.3, 0.26, 0.5)
const MOVED := Color("7fb4e8")

var board: GridInventory
var bag: ItemInstance
var level := 0
## 现在看着的折法（同 [method BagFold.moves_of]）
var moves: Array = []
## 点起来的角；(-1, -1) = 没点
var picked := NONE
## 折成之后叫（存档、刷新）
var done := Callable()
var view: InventoryView
var note: Label
var ok_key: Button
var reset_key: Button
var _host: CenterContainer
var _marks: Control
var _font: Font

const NONE := Vector2i(-1, -1)


static func open(host: Control, p_board: GridInventory, uid: int, p_level: int, font: Font, on_done: Callable = Callable()) -> BagFoldBox:
	var it := p_board.get_item(uid) if p_board != null else null
	if host == null or p_level < 1 or it == null or BagFold.bag_why(it) != "":
		return null
	var b := BagFoldBox.new()
	b.name = "BagFoldBox"
	b.board = p_board
	b.bag = it
	b.level = p_level
	b.moves = BagFold.moves_of(it)
	b.done = on_done
	b._font = font
	host.add_child(b)
	return b


## 原因写成一句（[param r] = [method BagFold.check] 的结果）
static func why_text(r: Dictionary) -> String:
	if bool(r["ok"]):
		return ""
	var t := UiText.t("fold.why_%s" % r["why"])
	var it := r.get("item") as ItemInstance
	return t % (Names.of(it.def) if it != null else UiText.t("fold.something")) if "%s" in t else t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 10
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var paper := UiTheme.panel(PanelContainer.new(), 24, UiTheme.PANEL_PARCHMENT)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	mid.add_child(paper)
	var col := UiTheme.vbox(12)
	paper.add_child(col)
	var title := UiTheme.make_label(UiText.t("fold.title") % Names.of(bag.def), 24, UiTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_host = CenterContainer.new()
	col.add_child(_host)
	note = UiTheme.make_wrapped("", 16, UiTheme.INK, 420.0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.custom_minimum_size.y = 48.0
	col.add_child(note)
	var keys := UiTheme.hbox(12)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	reset_key = UiTheme.make_stone_button(UiText.t("fold.reset"), reset, false, Vector2.ZERO, 18)
	keys.add_child(reset_key)
	keys.add_child(UiTheme.make_stone_button(UiText.t("fold.cancel"), close, false, Vector2.ZERO, 18))
	ok_key = UiTheme.make_stone_button(UiText.t("fold.confirm"), confirm, true, Vector2.ZERO, 18)
	keys.add_child(ok_key)
	_show()


#region 动作
## 点棋盘上的一格：没挪的角 = 拿起来，挪出去的那格 = 放回去，拿着角时点外侧 = 挪过去
func press(cell: Vector2i) -> void:
	var p := BagFold.bag_cell(bag, cell)
	for m in moves:
		if m[1] == p:
			_try(_without(m[0]))
			return
	if picked != NONE and p != picked:
		var next := _with(picked, p)
		if BagFold.shape_why(_size(), next, level) == "":
			_try(next)
			return
	if BagFold.corners(_size()).has(p) and not _gone(p):
		picked = NONE if picked == p else p
		_show()
		return
	if picked != NONE:
		_show(UiText.t("fold.why_spot"))


func reset() -> void:
	_try([])


func confirm() -> bool:
	var r := BagFold.apply(board, bag, moves, level)
	if not r["ok"]:
		_show(why_text(r))
		return false
	if done.is_valid():
		done.call()
	close()
	return true


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
#endregion


## 现在能点的外侧格 → 挪过去会怎样（[method BagFold.check]）；没拿着角 = 空
func spots() -> Dictionary:
	var out := {}
	if picked == NONE:
		return out
	for p in BagFold.targets(_size(), picked, level, _others()):
		out[BagFold.board_cell(bag, p)] = BagFold.check(board, bag, _with(picked, p), level)
	return out


func _size() -> Vector2i:
	return BagFold.size_of(bag)


func _gone(corner: Vector2i) -> bool:
	return moves.any(func(m: Array) -> bool: return m[0] == corner)


func _without(corner: Vector2i) -> Array:
	return moves.filter(func(m: Array) -> bool: return m[0] != corner)


## 再挪一个角时留着的那些；到了这一级的上限就换掉原来那个
func _others() -> Array:
	return moves if moves.size() < BagFold.MAX_MOVES[level] else moves.slice(1)


func _with(corner: Vector2i, to: Vector2i) -> Array:
	return _others() + [[corner, to]]


func _try(next: Array) -> void:
	var r := BagFold.check(board, bag, next, level)
	if r["ok"]:
		moves = next
		picked = NONE
	_show(why_text(r))


func _show(why: String = "") -> void:
	var draft := board.layout_copy()
	BagFold.apply(draft, draft.get_item(bag.uid), moves, level)
	UiTheme.clear_children(_host)
	view = InventoryView.make(draft, _font, true)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(view)
	BoardFrame.wrap(view)
	BoardFrame.brown(view)
	view.cell_px = minf(CELL_MAX, floorf(480.0 / maxf(1.0, draft.size.y)))
	_marks = Control.new()
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_STOP
	_marks.draw.connect(_draw_marks)
	_marks.gui_input.connect(_on_input)
	view.add_child(_marks)
	note.text = why if why != "" else UiText.t("fold.pick_spot" if picked != NONE else "fold.pick_corner")
	note.add_theme_color_override("font_color", UiTheme.INK_CRIMSON if why != "" else UiTheme.INK)
	reset_key.disabled = moves.is_empty()
	ok_key.disabled = moves == BagFold.moves_of(bag)


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		press(view.cell_at_local(mb.position))
		_accept()
	elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and picked != NONE:
		picked = NONE
		_show()
		_accept()


func _accept() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _draw_marks() -> void:
	var around := spots()
	for c in around:
		_marks.draw_rect(_cell(c).grow(-3.0), FREE if around[c]["ok"] else TAKEN)
	for p in BagFold.corners(_size()):
		if not _gone(p):
			_marks.draw_rect(_cell(BagFold.board_cell(bag, p)).grow(-3.0), RING, false, 5.0 if p == picked else 2.0)
	for m in moves:
		_marks.draw_rect(_cell(BagFold.board_cell(bag, m[1])).grow(-3.0), MOVED, false, 3.0)


func _cell(c: Vector2i) -> Rect2:
	return Rect2(view.cell_origin_px(c), Vector2.ONE * view.cell_px)
