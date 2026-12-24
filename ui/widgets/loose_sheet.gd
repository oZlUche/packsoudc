## ENDS-01：【看全部】—— 手头的事一件不少地列出来，收起的那几行也在，能放回纸上
class_name LooseSheet
extends ColorRect

signal closed()

const WIDTH := 640.0
const MAX_H := 520.0

var paper: LoosePaper = null
var _scroll: ScrollContainer = null
var _list: VBoxContainer = null


## [param p_paper] 出征页上的那张纸：行的样子和点下去的事都和它一样
static func open(host: Control, p_paper: LoosePaper) -> LooseSheet:
	var s := LooseSheet.new()
	s.paper = p_paper
	s.name = "LooseSheet"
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
	var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 36, 24, 32, 26)
	center.add_child(note)
	var col := UiTheme.vbox(12)
	note.add_child(col)
	var title := UiTheme.label(Label.new(), 24, LoosePaper.INK)
	title.text = UiText.t("ends.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_scroll = UiTheme.vscroll()
	_scroll.custom_minimum_size.x = WIDTH
	col.add_child(_scroll)
	_list = UiTheme.vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var key := ScrollKey.primary(UiText.t("book.close"), close)
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(key)
	ModalFocus.open(self)


## [param rows] = [method LooseEnds.all_rows]，[param off] = 收起了哪几行
func fill(rows: Array[Dictionary], off: Array[String]) -> void:
	UiTheme.clear_children(_list)
	for hidden: bool in [false, true]:
		for row in rows:
			if off.has(row["id"]) == hidden:
				var line := paper.line(row, hidden)
				line.modulate.a = 0.65 if hidden else 1.0
				_list.add_child(line)
	_fit.call_deferred()


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(MAX_H, _list.get_combined_minimum_size().y)


func close() -> void:
	closed.emit()
	queue_free()
