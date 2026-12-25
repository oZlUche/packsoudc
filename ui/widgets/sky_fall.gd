## RAIN-SNOW-01：画面上的雨丝、雪片。铺满父控件，不挡鼠标；关了界面动画就停着不动
class_name SkyFall
extends Control

const RAIN_COUNT := 220
const SNOW_COUNT := 190
const RAIN_TINT := Color(0.16, 0.24, 0.36, 0.20)
const SNOW_TINT := Color(0.86, 0.92, 1.0, 0.12)
const RAIN_INK := Color(0.84, 0.92, 1.0, 0.68)
const SNOW_INK := Color(1.0, 1.0, 1.0, 0.88)
## 雪片的深色边：落在浅色的地上也看得见
const SNOW_EDGE := Color(0.30, 0.40, 0.54, 0.34)
const RAIN_SPEED := 1050.0
const SNOW_SPEED := 70.0
const MARGIN := 60.0

var kind: StringName = &""
var _now := 0.0
## 每一滴：x、y（0 到 1）、远近（0.5 到 1）、摆动的相位
var _drops: Array[Vector4] = []


## 不下雨雪返回 null
static func make(p_kind: StringName, moving: bool) -> SkyFall:
	if not RainSnow.KINDS.has(p_kind):
		return null
	var out := SkyFall.new()
	out.name = "SkyFall"
	out.kind = p_kind
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.clip_contents = true
	out.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in RAIN_COUNT if p_kind == RainSnow.RAIN else SNOW_COUNT:
		out._drops.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.5, 1.0), rng.randf() * TAU))
	out.set_process(moving)
	return out


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_now += delta
		queue_redraw()


func _draw() -> void:
	var raining := kind == RainSnow.RAIN
	draw_rect(Rect2(Vector2.ZERO, size), RAIN_TINT if raining else SNOW_TINT)
	var span := size + Vector2.ONE * MARGIN * 2.0
	if raining:
		var lines := PackedVector2Array()
		for d in _drops:
			var fall := _now * RAIN_SPEED * d.z
			var at := Vector2(fposmod(d.x * span.x - fall * 0.18, span.x), fposmod(d.y * span.y + fall, span.y)) - Vector2.ONE * MARGIN
			lines.append(at)
			lines.append(at + Vector2(-0.18, 1.0) * 34.0 * d.z)
		draw_multiline(lines, RAIN_INK, 1.6, true)
		return
	for d in _drops:
		var fall := _now * SNOW_SPEED * d.z
		var x := d.x * span.x + sin(_now * 0.9 + d.w) * 16.0 - fall * 0.25
		var at := Vector2(fposmod(x, span.x), fposmod(d.y * span.y + fall, span.y)) - Vector2.ONE * MARGIN
		draw_circle(at, 5.4 * d.z + 1.0, SNOW_EDGE)
		draw_circle(at, 5.4 * d.z, SNOW_INK)
