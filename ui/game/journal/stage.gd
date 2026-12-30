extends Node2D
## 普通升级和初种共用记录册，甄选不足三件时也用此布局。牌和工具栏仍在原容器中。窗口变大时书角、装饰线、书边、书签和扣环都保持原样，只拉长中间的纸。
const BOOK = preload("res://assets/ui/level/journal/book.png")
const Turn = preload("res://ui/game/journal/turn.gd")
const DURATION := 1.83
## 画稿照着这么大的窗口画，左边探出 OUT
const PAGE := Vector2(1176, 704)
const OUT := 62.0
## 可以拉长的几段（画稿坐标）。扣环那一条只拉环与环之间
const PAPER_X := [Vector2(150, 1080)]
const PAPER_Y := [Vector2(145, 540)]
const RINGS := 137.0
const RINGS_Y := [Vector2(145, 189), Vector2(226, 270), Vector2(307, 351), Vector2(388, 432), Vector2(469, 513)]
## 翻开的封面合着时盖住的那一块，跟着书一起变大
const LID := Rect2(-30, 31, 1242, 614)
var key: String
var _frame: Control
var _turn: Turn
var _audio: AudioStreamPlayer
var _blocker: Control


func _init(host: Control, pick: String):
	name = "UpgradeJournal"
	key = pick
	_frame = host


func _ready():
	set_process(false)
	set_process_input(false)
	_frame.resized.connect(_fit)
	_fit()


func _fit():
	queue_redraw()
	if _turn != null:
		_fit_turn()


func _fit_turn():
	_turn.scale = (LID.size + _frame.size - PAGE) / LID.size
	_turn.position = LID.position * (Vector2.ONE - _turn.scale)


func _draw():
	var wide := BOOK.get_size()
	var more := _frame.size - PAGE
	var cols := _cuts(wide.x, PAPER_X, more.x)
	var rows := _cuts(wide.y, PAPER_Y, more.y)
	_patch(_cuts(RINGS, [], 0.0), _cuts(wide.y, RINGS_Y, more.y))
	cols[0] = Vector4(RINGS, cols[0].y - RINGS, RINGS, cols[0].w - RINGS)
	_patch(cols, rows)


## 一条边切成几段：每段（画稿起点，画稿长，画出来的起点，画出来的长），多出来的 [param more] 平分给能拉长的
static func _cuts(whole: float, soft: Array, more: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var from := 0.0
	var at := 0.0
	var room := 0.0
	for s: Vector2 in soft:
		room += s.y - s.x
	for s: Vector2 in soft:
		out.append(Vector4(from, s.x - from, at, s.x - from))
		at += s.x - from
		var long := (s.y - s.x) * (1.0 + more / room)
		out.append(Vector4(s.x, s.y - s.x, at, long))
		at += long
		from = s.y
	out.append(Vector4(from, whole - from, at, whole - from))
	return out


func _patch(cols: Array[Vector4], rows: Array[Vector4]):
	for c in cols:
		for r in rows:
			draw_texture_rect_region(BOOK, Rect2(c.z - OUT, r.z, c.w, r.w), Rect2(c.x, r.x, c.y, r.y))


func play(modal: Control):
	_turn = Turn.new()
	_turn.z_index = 60
	add_child(_turn)
	_fit_turn()
	_audio = AudioStreamPlayer.new()
	_audio.stream = preload("res://assets/ui/level/journal/opening.wav")
	_audio.bus = AudioHub.SFX_BUS
	add_child(_audio)
	_blocker = Control.new()
	_blocker.name = "SkipJournal"
	modal.add_child(_blocker)
	_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blocker.gui_input.connect(_skip)
	set_process_input(true)
	set_process(true)
	_frame.modulate.a = 0
	_audio.play()


func _process(delta: float):
	if _covered():
		finish()
		return
	_turn.time += delta
	var t := _turn.time
	if t >= DURATION:
		finish()
		return
	_turn.queue_redraw()
	_frame.modulate.a = smoothstep(0, .13, t)
	_frame.pivot_offset = Vector2(_frame.size.x * .5, _frame.size.y * 2)
	_frame.scale = (
		Vector2.ONE
		* (1. - .05 * (1. - smoothstep(0, .2, t)) + .003 * sin(PI * smoothstep(.2, .34, t)))
	)


func _covered() -> bool:
	var top := ModalFocus.top_in(get_viewport())
	return top != null and not top.is_ancestor_of(self)


func _skip(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_blocker.accept_event()
		finish()


func _input(event: InputEvent):
	if event.is_action_pressed("ui_accept") and not _covered():
		get_viewport().set_input_as_handled()
		finish()


func finish():
	if _turn == null:
		return
	set_process(false)
	set_process_input(false)
	_frame.modulate.a = 1
	_frame.scale = Vector2.ONE
	_frame.pivot_offset = Vector2.ZERO
	_turn.hide()
	_turn.queue_free()
	_turn = null
	_audio.stop()
	if is_instance_valid(_blocker):
		_blocker.hide()
		_blocker.queue_free()
