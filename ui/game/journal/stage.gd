extends Node2D
## 只负责普通升级。牌和工具栏仍在原容器中，书页与窗口等比对齐。
const BOOK = preload("res://assets/ui/level/journal/book.png")
const Turn = preload("res://ui/game/journal/turn.gd")
const DURATION := 1.83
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
	scale = _frame.size / Vector2(1176, 704)


func _draw():
	draw_texture(BOOK, Vector2(-62, 0))


func play(modal: Control):
	_turn = Turn.new()
	_turn.z_index = 60
	add_child(_turn)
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
