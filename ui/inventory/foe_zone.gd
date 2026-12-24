## MAP07-D：首领会碰到背包的哪一块，直接画在棋盘上 —— 司锚人砸的那一列、涨潮夫人的水。战前和回放用同一份画法
class_name FoeZone
extends RefCounted

const ANCHOR := Color("c98a3a")
const WATER := Color(0.20, 0.52, 0.72, 0.42)
const FOAM := Color(0.75, 0.92, 0.98, 0.85)


## 战前：这名首领会砸、会淹哪里。[param low] = 这块棋盘是船往哪边歪的样子
static func draw_plan(view: InventoryView, trick: StringName, low: int) -> void:
	match trick:
		&"anchor_drop":
			var column := AnchorDrop.column_of(view.inventory, low)
			if column < 0:
				return
			var box := _column_box(view, column)
			view.draw_rect(box, Color(ANCHOR, 0.18))
			view.draw_rect(box.grow(-1.5), ANCHOR, false, 3.0)
			ItemPainter.draw_badge(view, UiText.t("trick.anchor_mark"), Rect2(box.position, Vector2(box.size.x, view.cell_px)))
		&"tide_rise":     # 先淹的画得深
			for i in TideRise.ROWS:
				draw_water(view, view.inventory, i + 1, i + 1, view.cell_px, 1.0 - 0.28 * i)


## 从最下面数第 [param from]～[param to] 行的水面；只画在能放东西的格上
static func draw_water(on: CanvasItem, board: GridInventory, from: int, to: int, cell: float, strength := 1.0) -> void:
	var bottom := TideRise.floor_of(board)
	for row in range(from, to + 1):
		var y := bottom - row + 1
		if bottom < 0 or y < 0:
			continue
		for x in board.size.x:
			if not board.is_covered(Vector2i(x, y)):
				continue
			var at := Vector2(x, y) * cell
			on.draw_rect(Rect2(at, Vector2(cell, cell)), Color(WATER, WATER.a * strength))
			if row == to:
				var wave := PackedVector2Array()
				for k in 9:
					wave.append(at + Vector2(cell * k / 8.0, sin(k * PI / 2.0) * cell * 0.05 + cell * 0.06))
				on.draw_polyline(wave, Color(FOAM, FOAM.a * strength), 2.0, true)


static func _column_box(view: InventoryView, column: int) -> Rect2:
	var top := -1
	var end := -1
	for y in view.inventory.size.y:
		if view.inventory.is_covered(Vector2i(column, y)):
			top = y if top < 0 else top
			end = y
	return Rect2(view.cell_origin_px(Vector2i(column, maxi(0, top))), Vector2(1, end - maxi(0, top) + 1) * view.cell_px)
