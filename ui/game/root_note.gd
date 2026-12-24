## MAP06-B 背包里点一格根须弹出的小牌：这一片多大、几格老了、换几块、花多少倒计时，和【拔掉】；
## 不花倒计时又有好几片时多一个【全部拔掉】。点别处、背包变了就收起
extends PanelContainer

const Self := preload("res://ui/game/root_note.gd")
const WIDTH := 236.0

## 按了拔：格子，或 (−1, −1) = 全部
signal chosen(at: Vector2i)

var _run: RunState
var _view: InventoryView
var _at := Vector2i(-1, -1)
var _col: VBoxContainer
var pull_key: Button
var all_key: Button
## MAP06-E：带着修枝刀才有
var keep_key: Button


## 接到 [param view] 上；这一章没有根须返回 null
static func attach(run: RunState, view: InventoryView) -> Self:
	var m := RootModule.of(run)
	if m == null:
		return null
	var n := Self.new()
	n.name = "RootNote"
	n._run = run
	n._view = view
	n.z_index = 30
	n.visible = false
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	n.custom_minimum_size.x = WIDTH
	UiTheme.stone(n, UiTheme.ART_STONE_SLATE)
	n._col = UiTheme.vbox(6)
	n.add_child(n._col)
	view.add_child(n)
	view.root_old = m.rule.old_after
	view.root_pressed.connect(n.open_at)
	run.board.changed.connect(n._on_board_changed)
	n._on_board_changed()
	return n


func open_at(cell: Vector2i) -> void:
	var m := RootModule.of(_run)
	if m == null or cell.x < 0 or (visible and _view.root_picked.has(cell)):
		close()
		return
	var p := m.preview(cell)
	var cells: Array[Vector2i] = p["cells"]
	if cells.is_empty():
		close()
		return
	_at = cell
	_view.root_picked = cells
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	var old := cells.filter(m.is_old).size()
	_line(UiText.t("root.size") % [cells.size(), old], 15, UiPalette.FG)
	var knot := _run.items.get_def(m.rule.knot_item)
	if int(p["knots"]) > 0:
		_line(UiText.t("root.gives") % [Names.of(knot), int(p["knots"])], 15, UiPalette.GOOD)
	else:
		_line(UiText.t("root.none") % m.rule.cells_per_knot, 14, UiPalette.DIM)
	_line(UiText.t("root.cost") % int(p["cost"]) if int(p["cost"]) > 0 else UiText.t("root.free"), 14, UiPalette.DIM)
	if int(p["closing_extract"]) >= 0:
		_line(UiText.t("fire.closes"), 14, UiPalette.STAMINA)
	if String(p["reason"]) in ["busy", "no_time"]:
		_line(UiText.t("root." + String(p["reason"])), 14, UiPalette.STAMINA)
	pull_key = _key(UiText.t("root.pull"), func() -> void: chosen.emit(_at))
	pull_key.disabled = String(p["reason"]) != ""
	all_key = null
	if int(p["cost"]) == 0 and m.clusters().size() > 1:
		all_key = _key(UiText.t("root.pull_all"), func() -> void: chosen.emit(Vector2i(-1, -1)))
		all_key.disabled = pull_key.disabled
	keep_key = null
	if m.has_knife():
		keep_key = _key(UiText.t("root.unkeep" if m.is_kept(cells) else "root.keep"), func() -> void: m.toggle_kept(_at))
	visible = true
	reset_size()
	_place(cells)


func _on_board_changed() -> void:
	close()
	var m := RootModule.of(_run)
	_view.root_kept = m.kept.duplicate() if m != null else [] as Array[Vector2i]


func close() -> void:
	visible = false
	if not _view.root_picked.is_empty():
		_view.root_picked = [] as Array[Vector2i]


func texts() -> Array[String]:
	var out: Array[String] = []
	for c in _col.get_children():
		if c is Label:
			out.append((c as Label).text)
	return out


## 摆在这一片的右边，右边不够摆左边，上下夹在棋盘里
func _place(cells: Array[Vector2i]) -> void:
	var lo := cells[0]
	var hi := cells[0]
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var box := get_combined_minimum_size()
	var x := _view.cell_origin_px(hi).x + _view.cell_px + 6.0
	if x + box.x > _view.size.x:
		var left := _view.cell_origin_px(lo).x - box.x - 6.0
		x = left if left >= 0.0 else maxf(0.0, _view.size.x - box.x)
	position = Vector2(x, clampf(_view.cell_origin_px(lo).y, 0.0, maxf(0.0, _view.size.y - box.y)))


func _line(text: String, px: int, color: Color) -> void:
	var l := UiTheme.make_label(text, px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 24.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(l)


func _key(caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.pressed.connect(action)
	_col.add_child(b)
	return b
