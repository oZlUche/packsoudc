## LETTER-01「窗台上的花」：一盆小白花，营地里的摆设。有图用图（home/window_flower），没有就画一盆
extends Control

const ART := "home/window_flower"
const SIZE := Vector2(56, 64)
const POT := Color("a5623f")
const POT_RIM := Color("bd7850")
const STEM := Color("5f8a4a")
const PETAL := Color("f6f3ea")
const HEART := Color("e3b94c")
## 三朵花的花心
const BLOOMS: Array[Vector2] = [Vector2(15, 20), Vector2(29, 11), Vector2(42, 22)]


func _init() -> void:
	name = "WindowFlower"
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = UiText.t("letters.flower")


func _draw() -> void:
	var art := UiTheme.art_cached(ART)
	if art != null:
		draw_texture_rect(art, Rect2(Vector2.ZERO, SIZE), false)
		return
	for at in BLOOMS:
		draw_line(Vector2(28, 44), at, STEM, 2.0, true)
	draw_circle(Vector2(20, 35), 4.0, STEM)
	draw_circle(Vector2(36, 34), 4.0, STEM)
	for at in BLOOMS:
		for i in 5:
			draw_circle(at + Vector2.UP.rotated(TAU * float(i) / 5.0) * 5.0, 4.0, PETAL)
		draw_circle(at, 2.5, HEART)
	draw_colored_polygon(PackedVector2Array([Vector2(14, 46), Vector2(42, 46), Vector2(38, 63), Vector2(18, 63)]), POT)
	draw_rect(Rect2(11, 42, 34, 6), POT_RIM)
