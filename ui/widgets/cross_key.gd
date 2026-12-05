## 局内叠层右上角的关闭键（作者 2026-12-05）：按钮本身就是一枚叉，墨色叉身 + 一圈浅色描边，不垫方格。
## 作者 12-05 第三版（「太过于正了，换一个外形，比如手写的感觉」）：叉身按笔法画成不规整的笔划 ——
## 每根叉臂是一条略弯的中心线（二次贝塞尔）+ 沿线变化的粗细，形状固定（不随机，每次一样）。
## [member style]：`brush` 毛笔（起笔圆顿、收笔出锋）/ `pencil` 铅笔草稿（每臂两道细线、出头）/ `marker` 马克笔（两臂长短不一、圆头）/
## `chisel` 刻刀（一头宽一头尖的楔形，同石刻）。悬停叉身转铜色，按下往下压 1。点得着的是整块方形
class_name CrossKey
extends Button

const FILL := Color("3a2c22")
const FILL_HOT := Color("8a5a2b")
const RIM := Color("efe4cc")
const STYLES: Array[StringName] = [&"brush", &"pencil", &"marker", &"chisel"]
## 默认笔法（作者从样稿里挑）
static var default_style: StringName = &"brush"
## 沿线取多少点
const SEG := 14

var style: StringName = &"brush"
var side := 40.0


static func make(p_side: float, tip: String, on_press: Callable, p_style: StringName = &"") -> CrossKey:
	var b := CrossKey.new()
	b.name = "Close"
	b.side = p_side
	b.style = p_style if p_style != &"" else default_style
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(p_side, p_side)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	return b


## 一笔：起点、终点、弯度（法线方向偏多少，单位 = 半边长）、粗细曲线（t → 半宽，单位同）、两头要不要圆头
class Stroke:
	var a: Vector2
	var b: Vector2
	var bow: float
	var width: Callable
	var cap_a: bool
	var cap_b: bool

	func _init(p_a: Vector2, p_b: Vector2, p_bow: float, p_width: Callable, p_cap_a := true, p_cap_b := true) -> void:
		a = p_a
		b = p_b
		bow = p_bow
		width = p_width
		cap_a = p_cap_a
		cap_b = p_cap_b


## 各笔法的几笔（坐标在 [-1, 1] 的方块里，y 向下）
static func strokes_of(p_style: StringName) -> Array[Stroke]:
	var out: Array[Stroke] = []
	match p_style:
		&"pencil":
			var thin := func(_t: float) -> float: return 0.055
			out.append(Stroke.new(Vector2(-0.92, -0.78), Vector2(0.86, 0.9), 0.06, thin))
			out.append(Stroke.new(Vector2(-0.8, -0.9), Vector2(0.95, 0.74), 0.1, thin))
			out.append(Stroke.new(Vector2(0.88, -0.86), Vector2(-0.9, 0.82), -0.05, thin))
			out.append(Stroke.new(Vector2(0.78, -0.95), Vector2(-0.82, 0.92), -0.11, thin))
		&"marker":
			var even := func(_t: float) -> float: return 0.15
			out.append(Stroke.new(Vector2(-0.9, -0.66), Vector2(0.72, 0.92), 0.09, even))
			out.append(Stroke.new(Vector2(0.62, -0.9), Vector2(-0.82, 0.68), 0.07, even))
		&"chisel":
			var wedge := func(t: float) -> float: return 0.2 * (1.0 - t) + 0.015
			out.append(Stroke.new(Vector2(-0.86, -0.84), Vector2(0.86, 0.86), 0.05, wedge, false, false))
			out.append(Stroke.new(Vector2(0.84, -0.88), Vector2(-0.84, 0.84), 0.07, wedge, false, false))
		_:     # brush：起笔圆顿、中段最粗、收笔出锋
			var brush := func(t: float) -> float:
				if t < 0.25:
					return lerpf(0.13, 0.19, t / 0.25)
				return lerpf(0.19, 0.01, pow((t - 0.25) / 0.75, 1.6))
			out.append(Stroke.new(Vector2(-0.82, -0.8), Vector2(0.9, 0.88), 0.13, brush, true, false))
			out.append(Stroke.new(Vector2(0.8, -0.84), Vector2(-0.88, 0.86), -0.1, brush, true, false))
	return out


func _draw() -> void:
	var state := UiDraw.button_state(self)
	var c := size * 0.5 + (Vector2(0, 1) if state == "pressed" else Vector2.ZERO)
	var scale_ := side * 0.42
	var rim := maxf(2.0, side * 0.06)
	var fill := FILL_HOT if state != "normal" else FILL
	var list := strokes_of(style)
	for s in list:
		_stroke(s, c, scale_, rim, RIM)
	for s in list:
		_stroke(s, c, scale_, 0.0, fill)


func _point(s: Stroke, t: float) -> Vector2:
	var d := s.b - s.a
	var n := Vector2(-d.y, d.x).normalized()
	var ctrl := (s.a + s.b) * 0.5 + n * s.bow
	return s.a.lerp(ctrl, t).lerp(ctrl.lerp(s.b, t), t)


func _stroke(s: Stroke, c: Vector2, k: float, grow: float, col: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in SEG + 1:
		var t := float(i) / SEG
		var p := _point(s, t)
		var tg := (_point(s, minf(1.0, t + 0.01)) - _point(s, maxf(0.0, t - 0.01))).normalized()
		var n := Vector2(-tg.y, tg.x)
		var hw := float(s.width.call(t)) * k + grow
		left.append(c + p * k + n * hw)
		right.append(c + p * k - n * hw)
	# 描边那一遍两头各伸出一点，尖头也包一圈
	if grow > 0.0:
		var t0 := (_point(s, 0.0) - _point(s, 0.02)).normalized()
		var t1 := (_point(s, 1.0) - _point(s, 0.98)).normalized()
		left.insert(0, c + _point(s, 0.0) * k + t0 * grow)
		right.append(c + _point(s, 1.0) * k + t1 * grow)
	right.reverse()
	var poly := left + right
	if Geometry2D.triangulate_polygon(poly).is_empty():
		return
	draw_colored_polygon(poly, col)
	if s.cap_a:
		draw_circle(c + _point(s, 0.0) * k, float(s.width.call(0.0)) * k + grow, col, true, -1.0, true)
	if s.cap_b:
		draw_circle(c + _point(s, 1.0) * k, float(s.width.call(1.0)) * k + grow, col, true, -1.0, true)
