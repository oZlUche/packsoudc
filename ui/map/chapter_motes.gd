## AV3：在地面与危险区之间画少量流动的纹样，复用 MapView 本来的重绘。
## 位置是屏幕坐标，和雨雪一样不跟随缩放。只用独立的固定相位，不消费对局随机数。
extends RefCounted

const ATLAS := preload("res://ui/map/chapter_motes.svg")
const CHAPTERS := [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine",
	&"frozen_ford", &"tangled_wood", &"stranded_hulk"]
const COUNTS := [23, 21, 12, 14, 23, 27, 21]
const TILE := 128.0

var _column := -1
var _time := 0.0
var _enabled := false


func select_chapter(id: StringName) -> void:
	_column = CHAPTERS.find(id)
	_time = 0.0


func advance(delta: float, enabled: bool, paused: bool) -> void:
	_enabled = enabled and _column >= 0
	if _enabled and not paused:
		_time += delta


func draw(view: Control) -> void:
	if not _enabled or view.size.x <= 0.0 or view.size.y <= 0.0:
		return
	var scale_factor := clampf(view.size.y / 900.0, 0.72, 1.25)
	for i: int in COUNTS[_column]:
		# 两个互质的步长把落点排开；近景稍大，远景较慢。
		var near := float((i * 13 + 5) % 31) / 31.0
		var cycle := _time * (0.105 + 0.055 * near) + i * 0.618034
		var f := fposmod(cycle, 1.0)
		var spot := Vector2(fposmod(0.13 + i * 0.75488 + floorf(cycle) * 0.33, 1.0),
			fposmod(0.2 + i * 0.56984, 1.0))
		var pos := view.size * (Vector2(0.05, 0.14) + spot * Vector2(0.90, 0.76))
		var alpha := sin(f * PI) * (0.44 + 0.34 * near)
		var radius := 10.0 + 8.0 * near
		var angle := 0.0
		var detail := i % 3 != 0
		match CHAPTERS[_column]:
			&"free_mode":
				pos += Vector2(sin(cycle * TAU) * 11.0, 55.0 - 110.0 * f)
				angle = 0.3 * sin(cycle * TAU)
				radius *= 0.68 if detail else 1.48
			&"clockwork_hourglass":
				if detail:
					pos.y += (f * f - 0.40) * 240.0
					radius *= 1.4
				else:
					angle = f * PI * (-1.0 if i % 2 else 1.0)
					radius *= 1.95
					alpha *= 0.58
			&"thunder_ridge":
				# 局部电弧缓亮、余辉衰减，避免整屏闪光。
				if detail:
					pos += Vector2(-110.0, 40.0) * (f - 0.5)
					angle = 0.6
				else:
					radius *= 3.9
					angle = near - 0.5
					alpha *= exp(-32.0 * (f - 0.4) * (f - 0.4))
			&"sunken_mine":
				# 一滴水沿抛物线落到同一点，再换成向外扩的水圈。
				detail = f >= 0.63
				if detail:
					radius *= lerpf(0.48, 3.2, (f - 0.63) / 0.37)
				else:
					pos.y -= 175.0 * (1.0 - f * f / (0.63 * 0.63))
			&"frozen_ford":
				pos += Vector2(132.0 * (0.5 - f), 50.0 * f + 11.0 * sin(cycle * TAU))
				angle = cycle * 2.2
			&"tangled_wood":
				if detail:
					pos += Vector2(24.0 * cos(cycle * TAU), 11.0 * sin(cycle * TAU * 2.0) - 48.0 * f)
					radius *= 1.45
				else:
					pos += Vector2(36.0 * sin(cycle * TAU) + f * 47.0, 116.0 * f - 58.0)
					angle = cos(cycle * TAU)
			&"stranded_hulk":
				if detail:
					pos += Vector2(75.0 * f, -116.0 * f * (1.0 - f))
				else:
					pos += Vector2(118.0 * (f - 0.5), 10.0 * sin(cycle * TAU))
					angle = sin(cycle * TAU) * 0.18
					radius *= 2.9
		if alpha < 0.025:
			continue
		var half := Vector2.ONE * radius * scale_factor
		var src := Rect2(Vector2(_column, int(detail)) * TILE, Vector2.ONE * TILE)
		view.draw_set_transform(pos, angle)
		view.draw_texture_rect_region(ATLAS, Rect2(-half, half * 2.0), src, Color(1, 1, 1, alpha))
	view.draw_set_transform(Vector2.ZERO)
