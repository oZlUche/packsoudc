## TROPHY-01 陈列室门口的画：七个人合抬一件东西。七件大件都带回过才挂。先用线条画着，等美术换
extends Control

const INK := Color("4a3626")
const PAPER := Color("d8c39a")
const WOOD := Color("7a5534")
const FOLK := 7


func _init() -> void:
	custom_minimum_size = Vector2(360, 150)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, custom_minimum_size)
	draw_rect(all, WOOD)
	draw_rect(all.grow(-9), PAPER)
	draw_rect(all.grow(-9), INK, false, 2.0)
	var ground := all.size.y - 26.0
	draw_line(Vector2(22, ground), Vector2(all.size.x - 22, ground), INK, 2.0)
	var load_box := Rect2(52, 28, all.size.x - 104, 30)
	draw_rect(load_box, INK.lerp(PAPER, 0.35))
	draw_rect(load_box, INK, false, 2.5)
	for i in FOLK:
		var x := lerpf(load_box.position.x + 14.0, load_box.end.x - 14.0, float(i) / (FOLK - 1))
		var head := Vector2(x, load_box.end.y + 15.0 + (i % 2) * 2.0)
		var hip := Vector2(x - 2.0, ground - 17.0)
		draw_circle(head, 6.0, INK)
		draw_line(head + Vector2(0, 5), hip, INK, 4.0)
		for side: float in [-1.0, 1.0]:
			draw_line(head + Vector2(0, 9), Vector2(x + side * 9.0, load_box.end.y), INK, 2.5)
			draw_line(hip, Vector2(x + side * 6.0 - 2.0, ground), INK, 3.0)
