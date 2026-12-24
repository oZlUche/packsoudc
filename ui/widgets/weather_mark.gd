## WEATHER-01：天候的小图标（美术留空，先用线条画）。停上去、点一下都把名字和一好一坏交给 [signal asked]，由屏自己显示
class_name WeatherMark
extends Button

signal asked()

const SIDE := 32.0

var kind: StringName = &""


func _init(p_kind: StringName = &"") -> void:
	kind = p_kind
	name = "WeatherMark"
	flat = true
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(k, StyleBoxEmpty.new())
	pressed.connect(func(): asked.emit())
	for s in [mouse_entered, focus_entered]:
		s.connect(func():
			queue_redraw()
			asked.emit())
	for s in [mouse_exited, focus_exited]:
		s.connect(queue_redraw)


func _draw() -> void:
	draw_kind(self, kind, Rect2(Vector2.ZERO, size), MapPlaque.GLOW if is_hovered() or has_focus() else MapPlaque.INK)


## 雾 = 三道波纹；雨 = 云和雨丝；赶集 = 挑起的布棚；兽群 = 爪印
static func draw_kind(on: CanvasItem, p_kind: StringName, r: Rect2, ink: Color) -> void:
	var u := r.size.x / 32.0
	var o := r.position
	var w := 2.4 * u
	match p_kind:
		Weather.FOG:
			for i in 3:
				var line := PackedVector2Array()
				for k in 13:
					line.append(o + Vector2(4 + k * 2, 9 + i * 7 + sin(k * 0.9 + i) * 2.0) * u)
				on.draw_polyline(line, ink, w, true)
		Weather.RAIN:
			on.draw_circle(o + Vector2(11, 12) * u, 5.0 * u, ink)
			on.draw_circle(o + Vector2(18, 10) * u, 6.5 * u, ink)
			on.draw_circle(o + Vector2(23, 13) * u, 4.5 * u, ink)
			for i in 3:
				var top := o + Vector2(11 + i * 6, 20) * u
				on.draw_line(top, top + Vector2(-2.5, 7) * u, ink, w, true)
		Weather.FAIR:
			on.draw_colored_polygon(PackedVector2Array([o + Vector2(4, 14) * u, o + Vector2(9, 5) * u, o + Vector2(23, 5) * u, o + Vector2(28, 14) * u]), ink)
			for i in 4:
				on.draw_circle(o + Vector2(7 + i * 6, 14) * u, 3.0 * u, ink)
			on.draw_line(o + Vector2(7, 16) * u, o + Vector2(7, 28) * u, ink, w, true)
			on.draw_line(o + Vector2(25, 16) * u, o + Vector2(25, 28) * u, ink, w, true)
			on.draw_line(o + Vector2(6, 22) * u, o + Vector2(26, 22) * u, ink, w, true)
		Weather.HERDS:
			on.draw_circle(o + Vector2(16, 21) * u, 6.0 * u, ink)
			for at in [Vector2(6.5, 15), Vector2(12.5, 8.5), Vector2(19.5, 8.5), Vector2(25.5, 15)]:
				on.draw_circle(o + at * u, 3.0 * u, ink)
