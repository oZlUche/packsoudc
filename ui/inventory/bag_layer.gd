## 玩家棋盘的底图。独立画布让包面着色器只处理底层，不影响道具和槽位。
extends RefCounted

const SURFACE := preload("res://ui/inventory/bag_surface.gdshader")
const LINING := preload("res://ui/inventory/bag_lining.gdshader")
const TRIM := {
	&"bag_small": Vector2(7.5, 6.0),
	&"bag_long": Vector2(11.5, 3.5),
	&"share_pack_4": Vector2(3, 3),
}

var _canvas: Array[RID] = []
var _materials: Array[ShaderMaterial] = []
var _used := 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for rid in _canvas:
			RenderingServer.free_rid(rid)


func clear() -> void:
	for i in _used:
		RenderingServer.canvas_item_clear(_canvas[i])
	_used = 0


func _next(parent: CanvasItem, shader: Shader) -> RID:
	if _used == _canvas.size():
		var canvas := RenderingServer.canvas_item_create()
		var material := ShaderMaterial.new()
		material.shader = shader
		RenderingServer.canvas_item_set_parent(canvas, parent.get_canvas_item())
		RenderingServer.canvas_item_set_draw_behind_parent(canvas, true)
		RenderingServer.canvas_item_set_draw_index(canvas, _used)
		RenderingServer.canvas_item_set_material(canvas, material.get_rid())
		_materials.append(material)
		_canvas.append(canvas)
	_used += 1
	return _canvas[_used - 1]


func lining(parent: CanvasItem, grid: GridInventory, cell: float, margin: float) -> void:
	var canvas := _next(parent, LINING)
	var material := _materials[0]
	var size := Vector2(grid.size) * cell
	var box := Rect2(Vector2.ZERO, size)
	material.set_shader_parameter("cell", cell)
	material.set_shader_parameter("size_px", size)
	material.set_shader_parameter("margin", margin)
	# 缺格处透出底图。用同一块画布的顶点位置连续计算纹理。
	if grid.blocked_count() > 0:
		for y in grid.size.y:
			for x in grid.size.x:
				if not grid.is_blocked(Vector2i(x, y)):
					RenderingServer.canvas_item_add_rect(canvas, Rect2(Vector2(x, y) * cell, Vector2.ONE * cell), Color.WHITE)
		return
	RenderingServer.canvas_item_add_rect(canvas, box.grow(margin), Color.WHITE)


func bag(parent: CanvasItem, item: ItemInstance, anchor: Vector2, cell: float) -> bool:
	var def := item.def
	var tex := ItemPainter.art_of(def, cell, ItemPainter.variant_of(item))
	if tex == null:
		return false
	var canvas := _next(parent, SURFACE)
	var material := _materials[_used - 1]
	if not material.has_meta(&"shape") or material.get_meta(&"shape") != def:
		var size := def.shape.size_rotated(0)
		var cells := def.cells_rotated(0)
		var irregular := cells.size() != size.x * size.y
		material.set_shader_parameter("cells", Vector2(size))
		material.set_shader_parameter("irregular", irregular)
		if irregular:
			var mask := Image.create(size.x, size.y, false, Image.FORMAT_R8)
			for point in cells:
				mask.set_pixelv(point, Color.WHITE)
			material.set_shader_parameter("footprint", ImageTexture.create_from_image(mask))
		material.set_shader_parameter("trim", TRIM.get(def.id, Vector2.ONE))
		material.set_shader_parameter("satchel", def.id == &"bag_small")
		material.set_shader_parameter("long_case", def.id == &"bag_long")
		material.set_shader_parameter("orbit", def.id in [&"star_ruler", &"bag_star_ruler", &"bag_star_cross", &"bag_star_fork"])
		material.set_meta(&"shape", def)
	RenderingServer.canvas_item_set_transform(canvas, ItemPainter.art_transform(def, item.rotation, anchor, cell))
	RenderingServer.canvas_item_add_texture_rect(canvas, ItemPainter.art_rect(def, cell), tex.get_rid())
	var mark := ItemPainter.mark_of(ItemPainter.faith_of(def), cell)
	if mark != null:
		parent.draw_texture_rect(mark, ItemPainter.mark_rect(def, item.rotation, anchor, cell), false)
	return true
