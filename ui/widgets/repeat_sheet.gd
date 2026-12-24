## STEWARD-01：【照上回再来】的差额单 —— 和上回比少了哪几件、哪几处联动因此断开、哪些没照上回来。
## 三颗键：回去整理、从仓库挑替代、带现有的出发（关窗，停在出发页）
class_name RepeatSheet
extends ColorRect

signal tidy_asked()
signal closed()

const TEXT_W := 760.0
const LIST_MAX_H := 540.0
const CELL := Vector2(158, 150)
## 名牌的缩放：收窄两边的空，长英文名放得下
const CELL_K := 0.5
const ICON := Vector2(64, 64)
const Repeat := preload("res://ui/game/repeat_departure.gd")

var plan: Repeat = null
var frame: OverlayFrame = null
## 正在挑替代
var picking := false
var go_key: ScrollKey = null
var pick_key: ScrollKey = null
var tidy_key: ScrollKey = null
var _scroll: ScrollContainer = null
var _list: VBoxContainer = null


static func open(host: Control, p_plan: Repeat) -> RepeatSheet:
	var s := RepeatSheet.new()
	s.plan = p_plan
	s.name = "RepeatSheet"
	s.color = NoticeModal.SHADE
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.z_index = 30     # 盖住第一次来的纸签（25）
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(s)
	s._build()
	return s


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	frame = OverlayFrame.new(16)
	frame.set_title(UiText.t("again.title"))
	center.add_child(frame)
	var col := UiTheme.vbox(16)
	frame.content.add_child(col)
	_scroll = UiTheme.vscroll()
	_scroll.custom_minimum_size.x = TEXT_W + 24.0
	col.add_child(_scroll)
	_list = UiTheme.vbox(12)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var row := UiTheme.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	tidy_key = ScrollKey.make(UiText.t("again.tidy"), func(): tidy_asked.emit())
	pick_key = ScrollKey.make(UiText.t("again.pick"), func(): pick())
	go_key = ScrollKey.primary(UiText.t("again.go"), close)
	pick_key.disabled = not plan.can_sub()
	pick_key.visible = not plan.missing.is_empty()
	for b: ScrollKey in [tidy_key, pick_key, go_key]:
		row.add_child(b)
	_fill()
	ModalFocus.open(self)


func pick() -> void:
	picking = true
	pick_key.hide()
	_fill()
	go_key.grab_focus()


func _fill() -> void:
	UiTheme.clear_children(_list)
	for i in plan.missing.size():
		_list.add_child(_row(i))
	for text in plan.notes:
		_list.add_child(UiTheme.rich_block(TEXT_W, 16, text))
	_fit.call_deferred()


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(LIST_MAX_H, _list.get_combined_minimum_size().y)


func _row(i: int) -> Control:
	var m: Dictionary = plan.missing[i]
	var def := plan.flow.items.get_def(StringName(String(m["row"]["id"])))
	var taken := plan.setup.board.get_item(int(m.get("sub", 0)))
	var box := UiTheme.hbox(14)
	box.name = "Missing_%d" % i
	var icon := TextureRect.new()
	icon.texture = ItemPainter.art_of(def) if def != null else null
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = ICON
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.modulate.a = 0.45
	box.add_child(icon)
	var col := UiTheme.vbox(4)
	box.add_child(col)
	var text := "[b]%s[/b]　%s" % [Names.of(def) if def != null else UiText.t("again.unknown"), UiText.t("again.why_" + String(m["why"]))]
	var links: Array = m.get("links", [])
	if not links.is_empty():
		text += "\n" + UiText.t("again.links") % UiText.t("setup.list_sep").join(links)
	if taken != null:
		text += "\n" + UiText.t("again.taken") % Names.of_item(taken)
	col.add_child(UiTheme.rich_block(TEXT_W - ICON.x - 14.0, 16, text))
	if picking and not m.get("bag", false):
		_add_subs(col, i, taken)
	return box


func _add_subs(col: Control, i: int, taken: ItemInstance) -> void:
	var choices: Array[ItemInstance] = [taken] as Array[ItemInstance] if taken != null else plan.subs(i)
	if choices.is_empty():
		col.add_child(UiTheme.rich_block(TEXT_W - ICON.x - 14.0, 15, UiText.t("again.no_sub")))
		return
	var tray := RecipeCell.shelf()
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var cells := UiTheme.hbox(0)
	tray.add_child(cells)
	for inst in choices:
		var cell := RecipeCell.make(StringName(str(inst.uid)), inst.def, Names.of_item(inst), CELL, CELL_K)
		cell.name = "Sub_%d" % inst.uid
		cell.selected = inst == taken
		cell.tooltip_text = Names.of_item(inst)
		cell.line_bottom = false
		cell.line_right = inst != choices.back()
		var uid := inst.uid
		cell.clicked.connect(func(_c: RecipeCell): toggle(i, uid))
		cells.add_child(cell)
	col.add_child(tray)


## 点一格：没挑过的换上，挑了的放回仓库
func toggle(i: int, uid: int) -> void:
	if int(plan.missing[i].get("sub", 0)) == uid:
		plan.drop_sub(i)
	else:
		plan.take_sub(i, uid)
	_fill.call_deferred()


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	queue_free()
	closed.emit()
