## 喊山的人的战前敌情（RIDGE-BOSS-03）：接下来十秒的一条线 —— 上面是你出手，下面是还来的回声，抵掉的那一下上下连成一点。
## 数据是 [method ValleyEcho.preview] 照此刻的背包真打出来的，挪一件就重算。挤得放不下小图时画成点
class_name EchoLine
extends Control

const SIZE := Vector2(460, 112)
const PAD := 20.0
const TOP := 26.0
const LOW := 84.0
const ICON := 32.0
const DOT := 3.5
const MET := Color(0.95, 0.78, 0.32)
const ECHO_ALPHA := 0.6

var data: Dictionary = {}
## uid → 道具
var items: Dictionary = {}


func _init() -> void:
	custom_minimum_size = SIZE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_line(p_data: Dictionary, board: GridInventory) -> void:
	data = p_data
	items.clear()
	for raw in (board.items() if board != null else []):
		items[(raw as ItemInstance).uid] = (raw as ItemInstance).def
	visible = not data.is_empty()
	queue_redraw()


func x_of(at: float) -> float:
	return PAD + (size.x - PAD * 2.0) * at / ValleyEcho.LINE_SEC


func _draw() -> void:
	if data.is_empty():
		return
	for y: float in [TOP, LOW]:
		draw_line(Vector2(PAD, y), Vector2(size.x - PAD, y), Color(UiTheme.INK, 0.45), 1.0)
	for s in int(ValleyEcho.LINE_SEC) + 1:     # 每秒一道刻痕，五秒长一点
		var h := 5.0 if s % 5 == 0 else 3.0
		for y: float in [TOP, LOW]:
			draw_line(Vector2(x_of(s), y - h), Vector2(x_of(s), y + h), Color(UiTheme.INK, 0.45), 1.0)
	var fires: Array = data["fires"]
	var met: Array = (data["echoes"] as Array).filter(func(e: Dictionary) -> bool: return e["met"])
	var back: Array = (data["echoes"] as Array).filter(func(e: Dictionary) -> bool: return not e["met"])
	for e: Dictionary in met:
		draw_line(Vector2(x_of(e["at"]), TOP), Vector2(x_of(e["at"]), LOW), MET, 2.0)
	_row(fires, TOP, 1.0)
	_row(back, LOW, ECHO_ALPHA)
	for e: Dictionary in met:
		draw_circle(Vector2(x_of(e["at"]), LOW), DOT * 1.8, MET)


## 一排：离上一个画了图的够远就画小图，不然画点
func _row(marks: Array, y: float, alpha: float) -> void:
	var last := -INF
	for m: Dictionary in marks:
		var x := x_of(m["at"])
		var def := items.get(int(m["uid"])) as ItemDef
		if def == null or def.shape == null or x - last < ICON:
			draw_circle(Vector2(x, y), DOT, Color(UiTheme.INK, alpha))
			continue
		last = x
		var n := def.shape.size_rotated(0)
		var cell := ICON / maxf(n.x, n.y)
		var anchor := Vector2(x, y) - Vector2(n) * cell * 0.5
		if not ItemPainter.draw_art(self, def, 0, anchor, cell, Color(1, 1, 1, alpha)):
			ItemPainter.draw_item(self, def.cells_rotated(0), anchor, cell, Color(ItemPainter.body_color(def), alpha), Color(ItemPainter.rarity_color(def), alpha))
		draw_set_transform_matrix(Transform2D.IDENTITY)
