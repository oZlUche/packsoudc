## HIDDEN-06 根下人家的地板：6×5 的棋盘，盖着根须，压着的东西透出轮廓；露出一角的看得见图和稀有度。
## 鼠标停着时画出一个 2×2 的淡框，点一下定住（[signal picked]），真砍由外面的键确认。规则都在 [RootHouse]
class_name RootHouseFloor
extends InventoryView

signal picked(at: Vector2i)

const CELL_SIDE := 72.0
const COVER := Color("2c2115")
const OUTLINE := Color("cdbb93")

var run: RunState = null
var cut := Vector2i(-1, -1)
var _aim := Vector2i(-1, -1)


static func of(p_run: RunState) -> RootHouseFloor:
	var v := RootHouseFloor.new()
	v.run = p_run
	v.cell_px = CELL_SIDE
	v.show_adjacency = false
	v.inventory = GridInventory.new(RootHouse.SIZE, 0, false)
	v.custom_minimum_size = Vector2(RootHouse.SIZE) * CELL_SIDE
	v.mouse_exited.connect(func() -> void: v._aim_at(Vector2i(-1, -1)))
	return v


## 鼠标附近的 2×2：鼠标尽量在正中，贴边时往里收
static func box_at(px: Vector2) -> Vector2i:
	return Vector2i((px / CELL_SIDE).round() - Vector2.ONE).clamp(Vector2i.ZERO, RootHouse.SIZE - RootHouse.CUT)


func _aim_at(at: Vector2i) -> void:
	if at != _aim:
		_aim = at
		queue_redraw()


## KEYS-01：砍得下去的每一处 2×2
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for y in RootHouse.SIZE.y - RootHouse.CUT.y + 1:
		for x in RootHouse.SIZE.x - RootHouse.CUT.x + 1:
			if RootHouse.can_cut(run, Vector2i(x, y)):
				out.append(Rect2(Vector2(x, y) * CELL_SIDE, Vector2(RootHouse.CUT) * CELL_SIDE))
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := box_at((event as InputEventMouseMotion).position)
		_aim_at(at if RootHouse.can_cut(run, at) else Vector2i(-1, -1))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pick(box_at((event as InputEventMouseButton).position))
		accept_event()


func pick(at: Vector2i) -> void:
	if RootHouse.can_cut(run, at):
		cut = at
		queue_redraw()
		picked.emit(at)


## 露出一格就叫得出名字
func _get_tooltip(px: Vector2) -> String:
	for one: Dictionary in run.root_house.items:
		if not one.got and RootHouse.shown(run, one) > 0 and cell_at_local(px) in RootHouse.cells_of(run, one):
			return RootHouseBox.name_of(run, one)
	return ""


func _draw() -> void:
	super()
	var left: Array = run.root_house.items.filter(func(one: Dictionary) -> bool: return not one.got)
	for one: Dictionary in left:
		if RootHouse.shown(run, one) > 0:
			_draw_item(one)
	for y in RootHouse.SIZE.y:
		for x in RootHouse.SIZE.x:
			if not RootHouse.is_open(run, Vector2i(x, y)):
				_draw_cover(Vector2i(x, y))
	for one: Dictionary in left:
		var tone := OUTLINE
		if RootHouse.shown(run, one) > 0:
			tone = UiPalette.rarity_color(run.items.get_def(StringName(String(one.id))).rarity)
		ItemPainter.draw_item(self, RootHouse.cells_of(run, one), Vector2.ZERO, cell_px, Color(tone, 0.16), tone)
	if _aim.x >= 0 and _aim != cut:
		draw_rect(Rect2(cell_origin_px(_aim), Vector2(RootHouse.CUT) * cell_px).grow(-2.0), Color(COLOR_AWARD, 0.45), false, 3.0)
	if cut.x >= 0:
		var r := Rect2(cell_origin_px(cut), Vector2(RootHouse.CUT) * cell_px).grow(-2.0)
		draw_rect(r, Color(COLOR_AWARD, 0.16), true)
		draw_rect(r, COLOR_AWARD, false, 4.0)


func _draw_item(one: Dictionary) -> void:
	var def := run.items.get_def(StringName(String(one.id)))
	var each: Array[Dictionary] = [one]
	if int(one.n) > 1:     # 两块叠一件：一格画一块
		each.clear()
		for c in RootHouse.cells_of(run, one):
			each.append({"x": c.x, "y": c.y, "rot": 0})
	for e in each:
		var at := cell_origin_px(Vector2i(e.x, e.y))
		if not ItemPainter.draw_art(self, def, e.rot, at, cell_px):
			ItemPainter.draw_label(self, def.shape.cells_rotated(e.rot), at, cell_px, Names.of(def), UiPalette.cjk_font(), 13, UiPalette.FG)


func _draw_cover(c: Vector2i) -> void:
	var o := cell_origin_px(c)
	var mid := o + Vector2.ONE * cell_px * 0.5
	draw_rect(Rect2(o, Vector2.ONE * cell_px).grow(-0.5), COVER, true)
	var bend := 1.0 if (c.x + c.y) % 2 == 0 else -1.0
	for d: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var n := c + d
		var joined := Rect2i(Vector2i.ZERO, RootHouse.SIZE).has_point(n) and not RootHouse.is_open(run, n)
		_draw_root_arm(mid, d, cell_px * (0.5 if joined else 0.36), bend, ROOT_OLD.lightened(0.12), cell_px * 0.09)
	for i in 4:
		_draw_root_arm(mid, Vector2.RIGHT.rotated(PI * 0.25 + PI * 0.5 * i), cell_px * 0.42, -bend, ROOT_OLD, cell_px * 0.05)
