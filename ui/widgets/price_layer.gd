## 摆在一块棋盘上面，给每件写一个金币数（SIGN-01「别信他」：收购价）。画在那件的右下角
extends Control

const FONT := 15
const PAPER := Color("e8d5a8")

var view: InventoryView = null
## `func(inst: ItemInstance) -> int`；小于 0 = 不写
var price_of: Callable


static func over(p_view: InventoryView, p_price_of: Callable) -> Control:
	var me := new()
	me.name = "Prices"
	me.view = p_view
	me.price_of = p_price_of
	me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_view.add_child(me)
	me.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_view.draw.connect(me.queue_redraw)
	return me


func _draw() -> void:
	if view == null or view.inventory == null:
		return
	var font := UiPalette.cjk_font_bold()
	var fs := UiTheme.sz(FONT)
	for inst: ItemInstance in view.inventory.items():
		var price := int(price_of.call(inst))
		var cells := inst.def.shape.cells_rotated(inst.rotation)
		if price < 0 or cells.is_empty():
			continue
		var last := cells[0]
		for c in cells:
			if [c.y, c.x] > [last.y, last.x]:
				last = c
		var text := str(price)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0
		var h := float(fs) + 5.0
		var box := Rect2(view.cell_origin_px(inst.origin + last) + Vector2(view.cell_px - w - 3.0, view.cell_px - h - 3.0), Vector2(w, h))
		draw_rect(box, PAPER)
		draw_rect(box, Color("3d2a18"), false, 1.0)
		draw_string(font, box.position + Vector2(4.0, h - 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("3d2a18"))
