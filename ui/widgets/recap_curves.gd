## LOSS-01：时间线 —— 生命一条、耐力一条，两边各画一根线；点一下或拖着走就停在那一刻
class_name RecapCurves
extends Control

signal moved(at: int)

const LANE := 62.0
const GAP := 8.0
const FOOT := 26.0
const LEFT := 44.0
const KEY_STEPS := 24
const RIGHT := 76.0
const INK: Array[Color] = [Color("3f7fc4"), Color("c2452f")]
const BACK := Color(0.10, 0.08, 0.06, 0.82)
const CURSOR := Color("ffc928")
const FONT_SIZE := 16
const SEALS := {BattleStats.RES_HP: "stats_strip/seal_hp", BattleStats.RES_STAMINA: "stats_strip/seal_vigor"}

var recap: FightRecap = null
var at := 0:
	set(v):
		at = v
		queue_redraw()
var _dragging := false
## 画哪几条（回放簿只画生命）
var pools: Array[StringName] = FightRecap.POOLS


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL


func lanes() -> Array[StringName]:
	return pools.filter(func(k: StringName) -> bool: return recap != null and recap.has_pool(k))


func _get_minimum_size() -> Vector2:
	return Vector2(480, lanes().size() * (LANE + GAP) + FOOT)


func _width() -> float:
	return maxf(1.0, size.x - LEFT - RIGHT)


func time_at(x: float) -> int:
	return roundi(clampf((x - LEFT) / _width(), 0.0, 1.0) * recap.duration)


func x_of(t: int) -> float:
	return LEFT + _width() * (float(t) / float(recap.duration) if recap.duration > 0 else 0.0)


## KEYS-01：时间轴切成一段一段走，确认 = 停在那一刻
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var step := _width() / KEY_STEPS
	for i in KEY_STEPS:
		out.append(Rect2(LEFT + step * i, 0.0, step, size.y))
	return out


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	var move := event as InputEventMouseMotion
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_dragging = press.pressed
		if press.pressed:
			moved.emit(time_at(press.position.x))
		accept_event()
	elif move != null and _dragging:
		moved.emit(time_at(move.position.x))
		accept_event()
	elif event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_right", true):
		var step := StatMath.from_float(0.5)
		moved.emit(clampi(at + (step if event.is_action_pressed(&"ui_right", true) else -step), 0, recap.duration))
		accept_event()


func _draw() -> void:
	if recap == null:
		return
	var font := UiPalette.cjk_font_bold()
	var px := UiTheme.sz(FONT_SIZE)
	var top := 0.0
	for key in lanes():
		var box := Rect2(LEFT, top, _width(), LANE)
		draw_rect(box, BACK)
		var seal := UiTheme.art_cached(SEALS[key])
		if seal != null:
			draw_texture_rect(seal, Rect2(2.0, top + (LANE - 36.0) * 0.5, 36.0, 36.0), false)
		for side: int in [1, 0]:
			_line(box, recap.curve(side, key), INK[side].lightened(0.25))
			var num := str(roundi(recap.pool_at(side, key, at).x))
			draw_string(font, Vector2(box.end.x + 8.0, top + LANE * (0.42 if side == 0 else 0.86)), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK[side])
		top += LANE + GAP
	var x := x_of(at)
	draw_line(Vector2(x, 0.0), Vector2(x, top - GAP), CURSOR, 2.0)
	var text := UiText.t("recap.seconds") % StatMath.to_float(at)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2(clampf(x - w * 0.5, 0.0, size.x - w), top + px * 0.9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LedgerRows.INK_LABEL)


## 高低 = 当前 / 上限；变的那一刻竖着走
func _line(box: Rect2, rows: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	var y := 0.0
	for row: Array in rows:
		var x := x_of(int(row[0]))
		if not pts.is_empty():
			pts.append(Vector2(x, y))
		y = lerpf(box.end.y - 3.0, box.position.y + 3.0, clampf(float(row[1]) / maxf(1.0, float(row[2])), 0.0, 1.0))
		pts.append(Vector2(x, y))
	pts.append(Vector2(box.end.x, y))
	if pts.size() >= 2:
		draw_polyline(pts, color, 2.0, true)
