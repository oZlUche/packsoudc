## P07-L1-21 A2：拖军功牌时同屏那几行（背包窗里盖在右栏人物卡上的一块深石板，拖着时才出现；没有窗的屏放在棋盘下面）。
## 阶位与下一阶、挪过去后包内空格前后、圈内加成（铜阶写只有位置）、按实例新受益 / 仍受益 / 不再受益，最后一句操练与协防不跟着走。
## 只在合法落点有预测时显示；落点不合法、回到原位、作废、松手、取消、关窗都藏起来（[method show_rows]）
class_name P07MarcusHonorRunNote
extends PanelContainer

const WIDTH := 272.0

var _lines: Array[Label] = []
var _col: VBoxContainer = null


func _init() -> void:
	name = "MarcusHonor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0.0)
	UiTheme.stone(self, UiTheme.ART_STONE_SLATE)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	visible = false


## 换成这几行（空 = 藏起来）；第一行是标题，最后一行写得淡一点
func show_rows(rows: Array[String]) -> void:
	visible = not rows.is_empty()
	while _lines.size() < rows.size():
		var l := UiTheme.make_label("", 13, UiPalette.FG)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(WIDTH - 24.0, 0.0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col.add_child(l)
		_lines.append(l)
	for i in _lines.size():
		_lines[i].visible = i < rows.size()
		if i < rows.size():
			_lines[i].text = rows[i]
			_lines[i].modulate = Color(1, 1, 1, 0.7) if i == rows.size() - 1 and rows.size() > 1 else Color.WHITE
	reset_size()


func texts() -> Array[String]:
	var out: Array[String] = []
	for l in _lines:
		if l.visible:
			out.append(l.text)
	return out
