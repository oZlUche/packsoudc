class_name DawnSun
extends Control
## NIGHT-01 结算页的日出：半个太阳从标题牌后面升起来，慢慢亮。纯代码画，不用图。

const SIZE := Vector2(320, 88)
const DISC := 44.0
const RAYS := 11
const RAY_FROM := 54.0
const RAY_TO := 82.0
const RISE_SEC := 1.2
const SUN := Color("d98a2b")
const RAY := Color("b8651f")

var _up := 0.0:
	set(v):
		_up = v
		queue_redraw()


func _init() -> void:
	name = "DawnSun"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(self, "_up", 1.0, RISE_SEC)


func _draw() -> void:
	var at := Vector2(size.x * 0.5, size.y + DISC * (1.0 - _up))
	draw_circle(at, DISC, Color(SUN, 0.9), true, -1.0, true)
	for i in RAYS:
		var way := Vector2.LEFT.rotated(PI * (i + 0.5) / RAYS)
		var far := RAY_TO if i % 2 == 0 else (RAY_FROM + RAY_TO) * 0.5
		draw_line(at + way * RAY_FROM, at + way * lerpf(RAY_FROM, far, _up), Color(RAY, 0.8 * _up), 4.0, true)
