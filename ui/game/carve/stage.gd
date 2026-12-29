## 个人质变。石料与凿刻共享 1600 × 900 坐标，选项始终来自 LevelPickPanel。
extends Node2D

const Carving = preload("res://ui/game/carve/marble.gd")
const SCALE := 492.0 / 443.0
const CENTER := Vector2(800, 450)
var frame: Control
var intro: Carving
var blocker: Control
var slab := Sprite2D.new()


func _init(host: Control) -> void:
	name = "StoneStage"
	frame = host
	slab.texture = preload("res://assets/ui/level/carve/slab.png")
	slab.scale = Vector2(1695.4, 922.3) / slab.texture.get_size()
	slab.position = Vector2(799.5, 504.35)
	slab.material = ShaderMaterial.new()
	slab.material.shader = preload("res://ui/game/carve/slab.gdshader")
	add_child(slab)


func _ready() -> void:
	get_parent().resized.connect(_fit)
	_fit()


func _fit() -> void:
	var room: Vector2 = get_parent().size
	scale = Vector2.ONE * SCALE
	position = room * 0.5 - CENTER * scale + Vector2(0, 9)


func play() -> void:
	frame.hide()
	intro = Carving.new()
	intro.name = "Carving"
	intro.backing = slab
	intro.revealed.connect(_show_cards)
	intro.finished.connect(_stop)
	add_child(intro)
	# 独立挡层消耗跳过的这次点击，不能让它落到牌上。
	blocker = Control.new()
	blocker.name = "SkipCarving"
	get_parent().get_parent().add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.gui_input.connect(_skip)


func _skip(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		blocker.accept_event()
		_stop()


func _show_cards() -> void:
	if is_instance_valid(blocker):
		blocker.hide()
		blocker.queue_free()
		blocker = null
	frame.show()


func _stop() -> void:
	_show_cards()
	if is_instance_valid(intro):
		intro.queue_free()
		intro = null
	slab.position = Vector2(799.5, 504.35)


func _input(event: InputEvent) -> void:
	if blocker == null or not event.is_action_pressed("ui_accept"):
		return
	var top := ModalFocus.top_in(get_viewport())     # 上面盖着背包：回车归背包（CHK-1225-96）
	if top == null or top.is_ancestor_of(self):
		get_viewport().set_input_as_handled()
		_stop()
