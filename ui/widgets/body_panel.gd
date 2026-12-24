## 465 试做（作者 2026-12-07：背包界面加一块像棋盘的身体界面，显示头、躯干和手脚，划分参考塔科夫）：
## 背包窗里的身体棋盘 —— 一块 6 × 9 的人形棋盘（缺格收边），按塔科夫的七个部位分区：头、胸、腹、左右臂、左右腿。
## 部位之间画粗分界线，停在格上用悬浮说明报部位名（图已经说清的不写字）。
## 现在只是界面：棋盘不进存档、不接拖拽、没有规则（部位伤等设计见报告 465，暂不实装）。
class_name BodyPanel
extends Control

## 身体棋盘一格多大（背包棋盘 72 的三分之二）
const CELL := 48.0
const COLS := 6
const ROWS := 9
## 七个部位：id → 占的格（左上角, 大小）。人像面朝玩家，屏幕左边是左臂、左腿（和塔科夫的伤情界面一样按「玩家看到的左」摆）
const ZONES := {
	&"head": [Rect2i(2, 0, 2, 2)],
	&"thorax": [Rect2i(1, 2, 4, 2)],
	&"stomach": [Rect2i(1, 4, 4, 2)],
	&"arm_l": [Rect2i(0, 2, 1, 4)],
	&"arm_r": [Rect2i(5, 2, 1, 4)],
	&"leg_l": [Rect2i(1, 6, 2, 3)],
	&"leg_r": [Rect2i(3, 6, 2, 3)],
}
## 部位分界线
const ZONE_LINE := Color("c9b48a")
const ZONE_LINE_W := 3.0
## SMALL-READ-01：衬在格子底下的人形轮廓，很淡（不写名字，看形状就知道这是身体）
const FIGURE := Color("c9b48a", 0.3)
const FIGURE_W := 2.5
## 框外留白（框的切图边距由 [BoardFrame] 自己算）
const GAP := 20.0

var grid: GridInventory = null
var view: InventoryView = null
var frame: BoardFrame = null
var _lines: Control = null


func _init() -> void:
	name = "Body"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 搭好身体棋盘；[param font] 同背包棋盘
func setup(font: Font) -> BodyPanel:
	grid = make_grid()
	view = InventoryView.make(grid, font)
	view.cell_px = CELL
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(view)
	frame = BoardFrame.wrap(view, "plain")
	frame.contour = grid     # 255 的轮廓框：边上的缺格收边，框沿人形走
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(BoardFrame.box("plain", false).content_margin_left)
	frame.add_theme_stylebox_override("panel", empty)
	view.seams = BoardFrame.brown_seams()     # 和背包棋盘同一块棕底
	_lines = Control.new()
	_lines.name = "ZoneLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_zone_lines)
	view.add_child(_lines)
	view.resized.connect(func():
		_lines.size = view.size
		_lines.queue_redraw())
	view.gui_input.connect(_on_view_input)
	custom_minimum_size = frame.get_combined_minimum_size()
	frame.resized.connect(func(): custom_minimum_size = frame.size)
	return self


## 人形棋盘：不在任何部位里的格都是缺格
static func make_grid() -> GridInventory:
	var g := GridInventory.new(Vector2i(COLS, ROWS))
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if zone_at(c) == &"":
				g.set_blocked(c, true)
	return g


## [param c] 这一格属于哪个部位（不属于任何部位 = &""）
static func zone_at(c: Vector2i) -> StringName:
	for id in ZONES:
		for r in ZONES[id]:
			if (r as Rect2i).has_point(c):
				return id
	return &""


## 每个部位几格
static func zone_cells(id: StringName) -> int:
	var n := 0
	for r in ZONES.get(id, []):
		n += (r as Rect2i).get_area()
	return n


## 部位名（悬浮说明用）
static func zone_name(id: StringName) -> String:
	return UiText.t("body.%s" % id)


## 人形轮廓：头一个圆，身子、两臂、两腿各一条圆角框，各在自己那几格里
func _draw_figure() -> void:
	_lines.draw_arc(Vector2(3.0, 1.0) * CELL, CELL * 0.68, 0.0, TAU, 40, FIGURE, FIGURE_W, true)
	for part: Rect2 in [Rect2(1.4, 2.3, 3.2, 3.5), Rect2(0.24, 2.3, 0.52, 3.4), Rect2(5.24, 2.3, 0.52, 3.4), Rect2(1.5, 6.2, 1.1, 2.6), Rect2(3.4, 6.2, 1.1, 2.6)]:
		var pts := PackedVector2Array()
		var r := minf(minf(part.size.x, part.size.y) * 0.5, 0.5)
		for k in 4:
			var out := Vector2(1, 1).rotated(k * PI * 0.5).snapped(Vector2.ONE)
			var c := part.get_center() + out * (part.size * 0.5 - Vector2(r, r))
			for i in 7:
				pts.append((c + Vector2.from_angle(k * PI * 0.5 + i * PI / 12.0) * r) * CELL)
		pts.append(pts[0])
		_lines.draw_polyline(pts, FIGURE, FIGURE_W, true)


## 两格属于不同部位的那条缝画粗线（缺格那边是框，不画）
func _draw_zone_lines() -> void:
	_draw_figure()
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			var z := zone_at(c)
			if z == &"":
				continue
			var p := view.cell_origin_px(c)
			var right := zone_at(c + Vector2i.RIGHT) if x + 1 < COLS else &""
			if right != &"" and right != z:
				_lines.draw_line(p + Vector2(CELL, 0), p + Vector2(CELL, CELL), ZONE_LINE, ZONE_LINE_W)
			var below := zone_at(c + Vector2i.DOWN) if y + 1 < ROWS else &""
			if below != &"" and below != z:
				_lines.draw_line(p + Vector2(0, CELL), p + Vector2(CELL, CELL), ZONE_LINE, ZONE_LINE_W)


## 停在哪个部位上，悬浮说明就报哪个部位
func _on_view_input(e: InputEvent) -> void:
	if not e is InputEventMouseMotion:
		return
	var c := Vector2i(((e as InputEventMouseMotion).position / CELL).floor())
	var z := zone_at(c)
	view.tooltip_text = zone_name(z) if z != &"" else ""
