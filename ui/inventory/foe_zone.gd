## MAP07-D：首领会碰到背包的哪一块，直接画在棋盘上 —— 司锚人砸的那一列、涨潮夫人的水、监工的灯路、编目的人登记的先后、合唱的三段水。战前和回放用同一份画法
class_name FoeZone
extends RefCounted

const ANCHOR := Color("c98a3a")
const WATER := Color(0.20, 0.52, 0.72, 0.42)
const INK := Color("5a3a78")
const LAMP := Color("e8b64a")
const DARK := Color(0.03, 0.03, 0.06, 0.5)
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
		BagCatalog.ID:     # 第几个被登记，写在每件的右下角
			var listed := BagCatalog.order(view.inventory)
			for i in listed.size():
				draw_listed(view, view.inventory, listed[i][1], i + 1, view.cell_px)
		&"lamp_sweep":     # MINE-BOSS-03
			draw_lamp_path(view)
		&"hull_choir":     # HULK-BOSS-03
			draw_flood_plan(view, low)


## 头六次涨水的先后：三段各描边，写着第几次轮到它；越早轮到的水越深
static func draw_flood_plan(view: InventoryView, low: int) -> void:
	var stops := HullChoir.plan(view.inventory, CombatantSpec.new(), low)
	var turns := {}
	for i in (HullChoir.SHOWN if not stops.is_empty() else 0):
		var stop := stops[i % stops.size()]
		var box := Rect2i(int(stop[0]), int(stop[1]), int(stop[2]), int(stop[3]))
		turns[box] = turns.get(box, PackedStringArray()) + PackedStringArray([str(i + 1)])
	for box: Rect2i in turns:
		var on: PackedStringArray = turns[box]
		draw_flood(view, view.inventory, box, view.cell_px, 1.0 - 0.3 * (int(on[0]) - 1))
		var area := Rect2(view.cell_origin_px(box.position), Vector2(box.size) * view.cell_px)
		view.draw_rect(area.grow(-1.5), FOAM, false, 2.0)
		ItemPainter.draw_badge(view, UiText.t("strip.list_sep").join(on), Rect2(area.position, Vector2(area.size.x, view.cell_px)))


## 水淹着 [param box] 这一段；只画在能放东西的格上，每列最上面一格有浪
static func draw_flood(on: CanvasItem, board: GridInventory, box: Rect2i, cell: float, strength := 1.0) -> void:
	for x in range(box.position.x, box.end.x):
		var top := true
		for y in range(box.position.y, box.end.y):
			if board.is_covered(Vector2i(x, y)):
				_water_cell(on, Vector2(x, y) * cell, cell, strength, top)
				top = false


## 少掉的一小时：每件武器右下角写头两圈各出手几次，「6+5」
static func draw_counts(view: InventoryView, counts: Dictionary) -> void:
	for uid: int in counts:
		var item := view.inventory.get_item(uid)
		if item != null:
			ItemPainter.draw_badge(view, "+".join(PackedStringArray((counts[uid] as Array).map(func(n: int) -> String: return str(n)))),
				Rect2(Vector2(item.origin + _last_cell(item)) * view.cell_px, Vector2.ONE * view.cell_px))


## 最下面一行最靠右的那一格
static func _last_cell(item: ItemInstance) -> Vector2i:
	var last := Vector2i(-1, -1)
	for c in item.cells():
		if c.y > last.y or (c.y == last.y and c.x > last.x):
			last = c
	return last


## 编目的人：[param uids] 是第 [param round_] 个被登记的
static func draw_listed(on: CanvasItem, board: GridInventory, uids: Array, round_: int, cell: float) -> void:
	for uid: int in uids:
		var item := board.get_item(uid)
		if item == null:
			continue
		for c in item.cells():
			var at := Vector2(item.origin + c) * cell
			on.draw_rect(Rect2(at, Vector2(cell, cell)), Color(INK, 0.34 - 0.08 * round_))
		ItemPainter.draw_badge(on, str(round_), Rect2(Vector2(item.origin + _last_cell(item)) * cell, Vector2(cell, cell)))


## 灯头一趟怎么走：每一块描边，写着第几秒到；先到的描得深，前后两块之间连一笔
static func draw_lamp_path(view: InventoryView) -> void:
	var stops := LampSweep.plan(view.inventory, CombatantSpec.new()).filter(func(b: Array) -> bool: return int(b[0]) == LampSweep.SIDE)
	var times := LampSweep.arrivals(stops.size(), view.foe_swing)
	var last := Vector2.INF
	for i in stops.size():
		var box := Rect2(view.cell_origin_px(Vector2i(int(stops[i][1]), int(stops[i][2]))), Vector2(int(stops[i][3]), int(stops[i][4])) * view.cell_px)
		var ink := Color(LAMP, 1.0 - 0.6 * i / maxf(1.0, stops.size() - 1.0))
		if i == 0:
			view.draw_rect(box, Color(LAMP, 0.16))
		view.draw_rect(box.grow(-2.5), ink, false, 3.0)
		if last != Vector2.INF:
			view.draw_line(last, box.get_center(), Color(LAMP, 0.55), 2.0, true)
		last = box.get_center()
		ItemPainter.draw_badge(view, UiText.t("trick.lamp_stop") % StatMath.to_int(times[i]), Rect2(box.position, Vector2(view.cell_px, view.cell_px)))


## 回放：灯照着 [param lit] 那块，别处暗下来
static func draw_dark(on: CanvasItem, board: GridInventory, lit: Rect2i, cell: float) -> void:
	for y in board.size.y:
		for x in board.size.x:
			if board.is_covered(Vector2i(x, y)) and not lit.has_point(Vector2i(x, y)):
				on.draw_rect(Rect2(Vector2(x, y) * cell, Vector2(cell, cell)), DARK)
	on.draw_rect(Rect2(Vector2(lit.position) * cell, Vector2(lit.size) * cell).grow(-1.5), LAMP, false, 3.0)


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
			_water_cell(on, at, cell, strength, row == to)


static func _water_cell(on: CanvasItem, at: Vector2, cell: float, strength: float, wavy: bool) -> void:
	on.draw_rect(Rect2(at, Vector2(cell, cell)), Color(WATER, WATER.a * strength))
	if wavy:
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
