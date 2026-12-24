## HIDDEN-07 晃货舱的地板：6×5 的格子、三根柱子、四面的舱口（开着的那扇是缺口），五只箱子写着里面是什么。
## 选了一边（[method aim]）就画出每只箱子会停在哪，滑得出去的画在舱口外面。规则都在 [RollingHold]
class_name RollingHoldFloor
extends Control

const CELL := 68.0
## 舱壁多厚：舱口画在这一圈里
const WALL := 20.0
const FLOOR_FILL := Color("3a2d1f")
const LINE := Color("54422e")
const HULL := Color("6b4f33")
const SHUT := Color("4a3622")
const POST := Color("8d6d49")
const CRATE := Color("a57b48")
const CRATE_EDGE := Color("e0bd84")

var run: RunState = null
var dir := -1


static func of(p_run: RunState) -> RollingHoldFloor:
	var v := RollingHoldFloor.new()
	v.run = p_run
	v.custom_minimum_size = Vector2(RollingHold.SIZE) * CELL + Vector2.ONE * WALL * 2.0
	return v


func aim(p_dir: int) -> void:
	dir = p_dir
	queue_redraw()


func rect_px(r: Rect2i) -> Rect2:
	return Rect2(Vector2(r.position) * CELL + Vector2.ONE * WALL, Vector2(r.size) * CELL)


## 第 [param side] 面的舱口在舱壁上的那一段
func hatch_px(side: int) -> Rect2:
	var d := RollingHold.DIRS[side]
	var at: int = run.rolling_hold.hatches[side]
	var room := Vector2(RollingHold.SIZE) * CELL
	if d.x == 0:
		return Rect2(WALL + at * CELL, 0.0 if d.y < 0 else WALL + room.y, RollingHold.HATCH * CELL, WALL)
	return Rect2(0.0 if d.x < 0 else WALL + room.x, WALL + at * CELL, WALL, RollingHold.HATCH * CELL)


func _get_tooltip(at: Vector2) -> String:
	for i in run.rolling_hold.boxes.size():
		var box: Dictionary = run.rolling_hold.boxes[i]
		if not box.got and rect_px(RollingHold.rect_of(box)).has_point(at):
			return RollingHoldBox.name_of(run, run.rolling_hold.goods[i])
	return ""


func _draw() -> void:
	var room := rect_px(Rect2i(Vector2i.ZERO, RollingHold.SIZE))
	draw_rect(Rect2(Vector2.ZERO, size), HULL, true)
	draw_rect(room, FLOOR_FILL, true)
	for x in range(1, RollingHold.SIZE.x):
		draw_line(room.position + Vector2(x * CELL, 0), room.position + Vector2(x * CELL, room.size.y), LINE, 1.0)
	for y in range(1, RollingHold.SIZE.y):
		draw_line(room.position + Vector2(0, y * CELL), room.position + Vector2(room.size.x, y * CELL), LINE, 1.0)
	for side in RollingHold.DIRS.size():
		var h := hatch_px(side)
		if side == int(run.rolling_hold.side):
			draw_rect(h, FLOOR_FILL, true)
			draw_rect(h, InventoryView.COLOR_AWARD, false, 3.0)
		else:
			draw_rect(h.grow(-3.0), SHUT, true)
	for i: int in run.rolling_hold.pillars:
		@warning_ignore("integer_division")
		var mid := rect_px(Rect2i(i % RollingHold.SIZE.x, i / RollingHold.SIZE.x, 1, 1)).get_center()
		draw_circle(mid, CELL * 0.4, POST.darkened(0.4))
		draw_circle(mid, CELL * 0.32, POST)
	for i in run.rolling_hold.boxes.size():
		var box: Dictionary = run.rolling_hold.boxes[i]
		if not box.got:
			_draw_crate(rect_px(RollingHold.rect_of(box)).grow(-3.0), run.rolling_hold.goods[i])
	if dir >= 0:
		_draw_stops()


func _draw_crate(r: Rect2, good: Dictionary) -> void:
	draw_rect(r, CRATE, true)
	draw_rect(r, CRATE_EDGE, false, 2.0)
	var side := minf(r.size.x, r.size.y) - 10.0
	var tex := CoinLabel.coin_texture() if String(good.id) == "" else ItemPainter.icon_by_id(StringName(String(good.id)), side)
	if tex != null:
		var fit := tex.get_size() * minf(side / tex.get_size().x, side / tex.get_size().y)
		draw_texture_rect(tex, Rect2(r.get_center() - fit * 0.5, fit), false)
	else:
		_draw_name(r, RollingHoldBox.short_of(run, good))
	if int(good.n) > 1:
		ItemPainter.draw_badge(self, "×%d" % good.n if String(good.id) != "" else str(int(good.n)), Rect2(r.end - Vector2(28, 20), Vector2(26, 18)))


## 没有图的写名字，贴着上沿，给右下角的件数让开
func _draw_name(r: Rect2, text: String) -> void:
	var font := UiPalette.cjk_font()
	draw_multiline_string(font, Vector2(r.position.x + 2.0, r.position.y + 14.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4.0, 13, 2, Color("2a1c0e"))


## 会停的地方画淡框，从现在的位置拉一条线过去；滑得出去的画到舱口外头
func _draw_stops() -> void:
	var after := RollingHold.slide(run.rolling_hold, dir)
	var d := Vector2(RollingHold.DIRS[dir])
	for i in after.size():
		var box: Dictionary = run.rolling_hold.boxes[i]
		if box.got:
			continue
		var from := rect_px(RollingHold.rect_of(box))
		var to := rect_px(RollingHold.rect_of(after[i]))
		if after[i].got:
			to.position += d * WALL
		elif from == to:
			continue
		var tone := InventoryView.COLOR_AWARD if after[i].got else Color.WHITE
		draw_line(from.get_center(), to.get_center(), Color(tone, 0.8), 3.0)
		draw_rect(to.grow(-5.0), Color(tone, 0.18), true)
		draw_rect(to.grow(-5.0), tone, false, 3.0)
