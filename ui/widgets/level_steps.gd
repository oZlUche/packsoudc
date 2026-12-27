## 选牌窗顶上的一排等级（草图 docs/plans/2026-12-21-navigation/level.html）：代替「升到几级、这张是第几级的、还要选几次」三行字。
## 圆的是普通一级，菱形是质变那一级；填深色的是现在这一张，填浅色的选过了，粗边的还欠着，细边的还没到
class_name LevelSteps
extends Control

const SHOWN := 7
const PITCH := 100.0
const RADIUS := 23.0
const FONT_SIZE := 20
const HEIGHT := 60.0
const LINE := Color("b89a6a")
const DARK := Color("4a3520")
const DONE := Color("dcc99c")
const NODE := Color("f3e8cc")
const NIGHT_NODE := Color("2a2538")
const NIGHT_DONE := Color("8a6a34")
const NIGHT_NOW := Color("e8bd5c")
const NIGHT_LINE := Color("c79a4c")
const NIGHT_TEXT := Color("f3e2b4")

## 摆着的几级，从小到大
var levels: Array[int] = []
var current := 0
## 现在到几级了（欠着的到这一级为止）
var top := 0
var quals: Array[int] = []
## 在夜空上：没到的深底浅字，现在这一张亮金
var night := false:
	set(v):
		night = v
		queue_redraw()


func _init() -> void:
	name = "LevelSteps"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(PITCH * (SHOWN - 1) + RADIUS * 3.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


## [param opening] = 开局那一次质变：从第 1 级摆起，1 也是菱形
func show_level(p_current: int, p_top: int, p_quals: Array[int], cap: int, opening: bool = false) -> void:
	current = p_current
	top = p_top
	quals = p_quals.duplicate()
	if opening:
		quals.append(1)
	var first := clampi(mini(current - 3, top - 4), 1 if opening else 2, maxi(1, cap - SHOWN + 1))
	levels.assign(range(first, mini(first + SHOWN, cap + 1)))
	queue_redraw()


func _draw() -> void:
	var y := size.y * 0.5
	var x0 := (size.x - PITCH * (levels.size() - 1)) * 0.5
	var font := UiPalette.cjk_font_bold()
	var px := UiTheme.sz(FONT_SIZE)
	for i in range(1, levels.size()):
		draw_line(Vector2(x0 + PITCH * (i - 1) + RADIUS + 5.0, y), Vector2(x0 + PITCH * i - RADIUS - 5.0, y), LINE, 2.0)
	for i in levels.size():
		var lv := levels[i]
		var at := Vector2(x0 + PITCH * i, y)
		var owed := lv > current and lv <= top
		var now := lv == current
		var fill := (NIGHT_NOW if now else NIGHT_DONE if lv < current else NIGHT_NODE) if night else DARK if now else DONE if lv < current else NODE
		var edge := (NIGHT_TEXT if now or owed else NIGHT_LINE) if night else DARK if now or owed else LINE
		var pts := PackedVector2Array()
		if quals.has(lv):
			var r := RADIUS * 1.2
			pts = [at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]
		else:
			for k in 40:
				pts.append(at + Vector2.from_angle(TAU * k / 40.0) * RADIUS)
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, edge, 3.0 if owed else 1.5, true)
		var text := str(lv)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, at + Vector2(-w * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, (DARK if now else NIGHT_TEXT) if night else NODE if now else DARK)
