## PUZZLE-01：试阵台的木桩。二十道小题都做完了就戴上一顶帽子。有图用图（home/bench_dummy、home/bench_dummy_hat），没有就画一个
class_name BenchDummy
extends Control

const ART := "home/bench_dummy"
const ART_HAT := "home/bench_dummy_hat"
const SIZE := Vector2(56, 72)
const WOOD := Color("a67c4e")
const WOOD_DARK := Color("6f4f30")
const ROPE := Color("d8c79a")
const HAT := Color("7c3b33")
const BAND := Color("e3b94c")

var hat := false


static func make(p_hat: bool) -> BenchDummy:
	var out := BenchDummy.new()
	out.name = "BenchDummy"
	out.hat = p_hat
	out.custom_minimum_size = SIZE
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.tooltip_text = UiText.t("puzzle.dummy")
	return out


func _draw() -> void:
	var art := UiTheme.art_cached(ART_HAT if hat else ART)
	if art != null:
		draw_texture_rect(art, Rect2(Vector2.ZERO, SIZE), false)
		return
	draw_line(Vector2(28, 66), Vector2(28, 22), WOOD_DARK, 9.0, true)
	draw_line(Vector2(8, 36), Vector2(48, 36), WOOD_DARK, 8.0, true)
	draw_line(Vector2(9, 35), Vector2(47, 35), WOOD, 4.0, true)
	draw_rect(Rect2(17, 30, 22, 28), WOOD)
	draw_rect(Rect2(17, 30, 22, 28), WOOD_DARK, false, 2.0)
	for y in [38.0, 48.0]:
		draw_line(Vector2(17, y), Vector2(39, y), ROPE, 2.5)
	draw_circle(Vector2(28, 21), 9.0, WOOD)
	draw_arc(Vector2(28, 21), 9.0, 0.0, TAU, 24, WOOD_DARK, 2.0, true)
	draw_rect(Rect2(14, 66, 28, 4), WOOD_DARK)
	if hat:
		draw_colored_polygon(PackedVector2Array([Vector2(18, 13), Vector2(21, 2), Vector2(35, 2), Vector2(38, 13)]), HAT)
		draw_rect(Rect2(18, 9, 20, 4), BAND)
		draw_line(Vector2(10, 14), Vector2(46, 14), HAT, 4.0, true)
