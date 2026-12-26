## WEATHER-01：天候的小图标（美术留空，先用线条画）。停上去、点一下都把名字和一好一坏交给 [signal asked]，由屏自己显示
class_name WeatherMark
extends Button

signal asked()

const SIDE := 32.0

var kind: StringName = &""
var tone := MapPlaque.INK
var lit := MapPlaque.GLOW


## 战前屏那一行的字号
const LINE_FONT := 17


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


## RAIN-SNOW-02 战前敌情里那一行：图标 + 这种天在战斗里的效果
static func battle_line(width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "WeatherLine"
	row.visible = false
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER     # 在敌方棋盘下面居中
	row.set_meta(&"room", width - SIDE - 10.0)
	var mark := WeatherMark.new()
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.focus_mode = Control.FOCUS_NONE
	row.add_child(mark)
	row.add_child(UiTheme.make_wrapped("", LINE_FONT, UiTheme.INK, width - SIDE - 10.0))
	return row


static func show_battle(row: HBoxContainer, p_kind: StringName) -> void:
	var words := RainSnow.battle_text(p_kind)
	row.visible = words != ""
	var mark := row.get_child(0) as WeatherMark
	mark.kind = p_kind
	mark.queue_redraw()
	var said := row.get_child(1) as Label
	said.text = words
	UiTheme.hug_text(said, float(row.get_meta(&"room")))


## 出发页右上便条里那一块：图标 + 名字 + 效果
static func trip_note(width: float, p_ink: Color) -> HBoxContainer:
	var row := battle_line(width)
	row.name = "TripWeather"
	var mark := row.get_child(0) as WeatherMark
	mark.tone = UiTheme.INK     # 便条是浅底
	var words := UiTheme.make_wrapped("", 16, p_ink, width - SIDE - 10.0)
	row.get_child(1).free()
	row.add_child(words)
	return row


static func show_trip(row: HBoxContainer, p_kind: StringName) -> void:
	row.visible = p_kind != &""
	var mark := row.get_child(0) as WeatherMark
	mark.kind = p_kind
	mark.queue_redraw()
	(row.get_child(1) as Label).text = Weather.tip(p_kind) if p_kind != &"" else ""


func _draw() -> void:
	draw_kind(self, kind, Rect2(Vector2.ZERO, size), lit if is_hovered() or has_focus() else tone)


## 雾 = 三道波纹；雨 = 云和雨丝；雪 = 六角雪花；赶集 = 挑起的布棚；兽群 = 爪印；
## 旧阵回光 = 圈里一道光；钟走慢了 = 钟面；上升风 = 往上的两道箭头；水退了 = 水面和往下的箭头；暖冬 = 冰面上一道裂口；汁水旺 = 一滴汁水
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
		Weather.RAIN, RainSnow.RAIN:
			on.draw_circle(o + Vector2(11, 12) * u, 5.0 * u, ink)
			on.draw_circle(o + Vector2(18, 10) * u, 6.5 * u, ink)
			on.draw_circle(o + Vector2(23, 13) * u, 4.5 * u, ink)
			for i in 3:
				var top := o + Vector2(11 + i * 6, 20) * u
				on.draw_line(top, top + Vector2(-2.5, 7) * u, ink, w, true)
		RainSnow.SNOW:
			for i in 3:
				var arm := Vector2.from_angle(PI / 6.0 + i * PI / 3.0)
				on.draw_line(o + (Vector2(16, 16) - arm * 12.0) * u, o + (Vector2(16, 16) + arm * 12.0) * u, ink, w, true)
				for way: float in [-1.0, 1.0]:
					var knot := Vector2(16, 16) + arm * 7.0 * way
					for turn: float in [-0.9, 0.9]:
						on.draw_line(o + knot * u, o + (knot + arm.rotated(turn) * 5.0 * way) * u, ink, w * 0.8, true)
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
		Weather.GLOW:
			on.draw_arc(o + Vector2(16, 16) * u, 11.0 * u, 0.0, TAU, 32, ink, w, true)
			on.draw_colored_polygon(PackedVector2Array([o + Vector2(16, 7) * u, o + Vector2(20, 16) * u, o + Vector2(16, 25) * u, o + Vector2(12, 16) * u]), ink)
		Weather.SLOW:
			on.draw_arc(o + Vector2(16, 16) * u, 11.0 * u, 0.0, TAU, 32, ink, w, true)
			on.draw_line(o + Vector2(16, 16) * u, o + Vector2(16, 9) * u, ink, w, true)
			on.draw_line(o + Vector2(16, 16) * u, o + Vector2(21, 19) * u, ink, w, true)
		Weather.UPDRAFT:
			for i in 2:
				on.draw_polyline(PackedVector2Array([o + Vector2(7, 16 + i * 9) * u, o + Vector2(16, 7 + i * 9) * u, o + Vector2(25, 16 + i * 9) * u]), ink, w, true)
		Weather.LOW_WATER:
			on.draw_line(o + Vector2(16, 4) * u, o + Vector2(16, 16) * u, ink, w, true)
			on.draw_polyline(PackedVector2Array([o + Vector2(11, 12) * u, o + Vector2(16, 17) * u, o + Vector2(21, 12) * u]), ink, w, true)
			var line := PackedVector2Array()
			for k in 13:
				line.append(o + Vector2(4 + k * 2, 25 + sin(k * 0.9) * 2.0) * u)
			on.draw_polyline(line, ink, w, true)
		Weather.MILD:
			on.draw_polyline(PackedVector2Array([o + Vector2(18, 3) * u, o + Vector2(12, 13) * u, o + Vector2(20, 18) * u, o + Vector2(14, 29) * u]), ink, w, true)
			for x in [3, 24]:
				on.draw_line(o + Vector2(x, 13) * u, o + Vector2(x + 6, 13) * u, ink, w, true)
				on.draw_line(o + Vector2(x, 20) * u, o + Vector2(x + 6, 20) * u, ink, w, true)
		Weather.SAP:
			on.draw_circle(o + Vector2(16, 20) * u, 7.0 * u, ink)
			on.draw_colored_polygon(PackedVector2Array([o + Vector2(16, 4) * u, o + Vector2(22, 17) * u, o + Vector2(10, 17) * u]), ink)
