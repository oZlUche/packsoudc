## P07-L1-21 A2：拖军功牌时棋盘上的符号（盖在棋盘视图上，不吃鼠标）。落点的圈按这一阶的实际覆盖格描边（金阶带对角，
## 出界、缺格已裁掉），受影响的武器在它左上那格角上标 + 新受益、= 仍受益、− 不再受益。没有预测时什么都不画
class_name P07MarcusHonorRunMarks
extends Control

const GAIN := Color("4f9a3a")
const KEEP := Color("b08a4a")
const LOSE := Color("b0412e")

var view: InventoryView = null
## {cells, gained, kept, lost}（[method P07MarcusHonorRun.marks]）
var marks: Dictionary = {}


func _init() -> void:
	name = "HonorMarks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func attach(v: InventoryView) -> void:
	view = v
	v.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_marks(m: Dictionary) -> void:
	marks = m
	queue_redraw()


func _draw() -> void:
	if view == null or marks.is_empty():
		return
	var px := view.cell_px
	for c in marks.get("cells", []):
		draw_rect(Rect2(view.cell_origin_px(c) + Vector2(2, 2), Vector2(px - 4, px - 4)), KEEP, false, 2.0)
	var font := get_theme_default_font()
	for row in [["gained", "+", GAIN], ["kept", "=", KEEP], ["lost", "−", LOSE]]:
		for uid in marks.get(row[0], []):
			var inst := view.inventory.get_item(int(uid))
			if inst == null:
				continue
			var at := view.cell_origin_px(inst.origin) + Vector2(4, 4)
			draw_circle(at + Vector2(9, 9), 10.0, row[2])
			draw_string(font, at + Vector2(3.5, 15), String(row[1]), HORIZONTAL_ALIGNMENT_CENTER, 12, 16, Color.WHITE)


func symbols() -> Dictionary:
	return marks
