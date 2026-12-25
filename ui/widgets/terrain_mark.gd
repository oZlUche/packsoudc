## TERRAIN-01 战场地形的画法：背包上淡淡一层底色加记号、受影响那几格描边；小地图角标和敌情那一行用同一个记号
class_name TerrainMark
extends Control

const INKS := {
	&"narrow_pass": Color("a5744e"),
	&"ankle_water": Color("4f9fc4"),
	&"loose_gravel": Color("9b978c"),
	&"tail_wind": Color("7fc3b4"),
	&"gear_floor": Color("cf9f45"),
	&"soft_moss": Color("83ab4c"),
}
const BACK := Color("241f1a")

var id: StringName = &""

## 战前屏那一行的字号
const LINE_FONT := 17


## 敌情里那一行：记号 + 一句话
static func line(width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TerrainLine"
	row.visible = false
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER     # 在敌方棋盘下面居中
	row.set_meta(&"room", width - 40.0)
	var mark := TerrainMark.new()
	mark.custom_minimum_size = Vector2(30, 30)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	row.add_child(UiTheme.make_wrapped("", LINE_FONT, UiTheme.INK, width - 40.0))
	return row


static func show_on(row: HBoxContainer, content: Dictionary) -> void:
	var words := Terrain.intel(content)
	row.visible = words != ""
	var mark := row.get_child(0) as TerrainMark
	mark.id = Terrain.id_of(Terrain.of(content))
	mark.queue_redraw()
	var said := row.get_child(1) as Label
	said.text = words
	UiTheme.hug_text(said, float(row.get_meta(&"room")))


func _draw() -> void:
	badge(self, id, size * 0.5, minf(size.x, size.y) * 0.5)


## 圆底小记号
static func badge(on: CanvasItem, terrain: StringName, center: Vector2, r: float) -> void:
	if not INKS.has(terrain):
		return
	on.draw_circle(center, r, BACK)
	on.draw_arc(center, r - 0.75, 0.0, TAU, 32, INKS[terrain], 1.5, true)
	sign_on(on, terrain, center, r * 0.62, (INKS[terrain] as Color).lightened(0.25))


## 垫在道具下面的底色和记号
static func draw_floor(view: InventoryView, terrain: Dictionary) -> void:
	var id_ := Terrain.id_of(terrain)
	var on := Terrain.cells(view.inventory, terrain)
	var ink: Color = INKS.get(id_, Color.WHITE)
	for c in on:
		var box := Rect2(view.cell_origin_px(c), Vector2.ONE * view.cell_px)
		view.draw_rect(box, Color(ink, 0.30))
		if id_ != Terrain.GEAR or on.size() < 4:
			_cut(view, id_, box.get_center(), view.cell_px * 0.30, ink)
	if id_ == Terrain.GEAR and on.size() == 4:
		_cut(view, id_, view.cell_origin_px(on[0]) + Vector2.ONE * view.cell_px, view.cell_px * 0.72, ink)


## 底下垫一道深色，浅色的皮包上也看得清
static func _cut(view: InventoryView, terrain: StringName, at: Vector2, r: float, ink: Color) -> void:
	sign_on(view, terrain, at + Vector2.ONE * 1.5, r, Color(BACK, 0.65))
	sign_on(view, terrain, at, r, ink.lightened(0.3))


## 压在道具上面的一圈边，被盖住也认得出是哪几格；碎石不连成片，再在角上放一颗小记号
static func draw_edge(view: InventoryView, terrain: Dictionary) -> void:
	var on := Terrain.cells(view.inventory, terrain)
	var id_ := Terrain.id_of(terrain)
	var ink := (INKS.get(id_, Color.WHITE) as Color).lightened(0.15)
	var n := view.cell_px
	for c in on:
		var at := view.cell_origin_px(c)
		if id_ == Terrain.GRAVEL and not view.inventory.items().all(func(i: ItemInstance) -> bool: return view.inventory.acts_as_bag(i.def) or not i.cells().has(c - i.origin)):
			badge(view, id_, at + Vector2.ONE * n * 0.8, n * 0.17)
		for side: Array in [[Vector2i.UP, Vector2(0, 1), Vector2(1, 0)], [Vector2i.DOWN, Vector2(0, -1), Vector2(1, 0)], [Vector2i.LEFT, Vector2(1, 0), Vector2(0, 1)], [Vector2i.RIGHT, Vector2(-1, 0), Vector2(0, 1)]]:
			if on.has(c + (side[0] as Vector2i)):
				continue
			var along: Vector2 = side[2]
			var from := at + (Vector2(n, 0) if side[0] == Vector2i.RIGHT else (Vector2(0, n) if side[0] == Vector2i.DOWN else Vector2.ZERO)) + (side[1] as Vector2) * 1.5
			view.draw_line(from, from + along * n, ink, 3.0)


static func sign_on(on: CanvasItem, terrain: StringName, at: Vector2, r: float, ink: Color) -> void:
	var w := maxf(1.5, r * 0.16)
	match terrain:
		Terrain.PASS:     # 两面石壁夹一条缝
			for s: float in [-1.0, 1.0]:
				on.draw_polyline(PackedVector2Array([at + Vector2(s * 0.75, -0.95) * r, at + Vector2(s * 0.35, -0.35) * r, at + Vector2(s * 0.6, 0.2) * r, at + Vector2(s * 0.3, 0.95) * r]), ink, w, true)
		Terrain.WATER:
			for row: float in [-0.4, 0.4]:
				var wave := PackedVector2Array()
				for k in 17:
					wave.append(at + Vector2(-1.0 + k / 8.0, row + sin(k * PI / 4.0) * 0.2) * r)
				on.draw_polyline(wave, ink, w, true)
		Terrain.GRAVEL:
			for s: Array in [[-0.45, 0.35, 0.5], [0.5, 0.45, 0.4], [0.05, -0.4, 0.42]]:
				var stone := PackedVector2Array()
				for k in 5:
					stone.append(at + (Vector2(float(s[0]), float(s[1])) + Vector2.UP.rotated(TAU * k / 5.0 + float(s[2]) * 4.0) * float(s[2])) * r)
				on.draw_colored_polygon(stone, ink)
		Terrain.WIND:
			for s: Array in [[-0.5, 0.5], [0.0, 0.95], [0.5, 0.35]]:
				var end := at + Vector2(float(s[1]) - 0.3, float(s[0])) * r
				on.draw_line(at + Vector2(-1.0, float(s[0])) * r, end, ink, w, true)
				on.draw_arc(end + Vector2(0, -0.2) * r, 0.2 * r, PI * 0.5, -PI * 0.8, 12, ink, w, true)
		Terrain.GEAR:
			on.draw_arc(at, r * 0.62, 0.0, TAU, 32, ink, w * 1.3, true)
			on.draw_circle(at, r * 0.18, ink)
			for k in 8:
				var d := Vector2.UP.rotated(TAU * k / 8.0)
				on.draw_line(at + d * r * 0.66, at + d * r, ink, w * 1.8, true)
		Terrain.MOSS:
			for s: Array in [[-0.5, 0.25, 0.42], [0.45, 0.3, 0.38], [0.0, -0.05, 0.5]]:
				on.draw_arc(at + Vector2(float(s[0]), float(s[1])) * r, float(s[2]) * r, PI, TAU, 16, ink, w, true)
			on.draw_line(at + Vector2(-0.95, 0.4) * r, at + Vector2(0.9, 0.4) * r, ink, w, true)
