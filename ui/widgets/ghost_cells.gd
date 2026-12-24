## AGAIN-01：盘面上缺的那几件画成浅影 —— 占的格铺一层淡色，上面是半透明的道具图。不挡拖放
class_name GhostCells
extends Control

const PAD := Color(1, 1, 1, 0.10)
const LINE := Color(1, 1, 1, 0.42)
const SHADE := Color(1, 1, 1, 0.38)

var view: InventoryView = null
var _cells: Array = []
var _items: ItemDatabase = null


static func over(p_view: InventoryView) -> GhostCells:
	var g := GhostCells.new()
	g.name = "Ghosts"
	g.view = p_view
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	p_view.add_child(g)
	return g


## [param cells] = 要画的那几件 [{"id", "x", "y", "rot"}]；空的 = 不画
func show_cells(cells: Array, items: ItemDatabase) -> void:
	_cells = cells
	_items = items
	queue_redraw()


func shown() -> Array:
	return _cells


func _draw() -> void:
	for c: Dictionary in _cells:
		var def := _items.get_def(StringName(String(c["id"])))
		if def != null:
			draw_ghost(self, view, def, c)


static func draw_ghost(on: Control, p_view: InventoryView, def: ItemDef, c: Dictionary) -> void:
	var rot := int(c.get("rot", 0))
	var at := Vector2i(int(c.get("x", 0)), int(c.get("y", 0)))
	var px := Vector2.ONE * p_view.cell_px
	var box := Rect2(p_view.cell_origin_px(at + def.cells_rotated(rot)[0]), px)
	for cell in def.cells_rotated(rot):
		var r := Rect2(p_view.cell_origin_px(at + cell), px)
		box = box.merge(r)
		on.draw_rect(r.grow(-3.0), PAD, true)
		on.draw_rect(r.grow(-3.0), LINE, false, 1.5)
	var tex := ShelfView.item_art(def)
	if tex == null:
		return
	var side := box.size if rot % 2 == 0 else Vector2(box.size.y, box.size.x)
	var k := minf(side.x / tex.get_width(), side.y / tex.get_height()) * 0.86
	on.draw_set_transform(box.get_center(), rot * PI * 0.5)
	on.draw_texture_rect(tex, Rect2(-tex.get_size() * k * 0.5, tex.get_size() * k), false, SHADE)
	on.draw_set_transform(Vector2.ZERO)
