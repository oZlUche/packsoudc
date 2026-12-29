## 个人质变。石料与凿刻共享 1600 × 900 坐标，选项始终来自 LevelPickPanel。
extends Node2D

const Carving = preload("res://ui/game/carve/marble.gd")
const SCALE := 492.0 / 443.0
const CENTER := Vector2(800, 450)
var frame: Control
var intro: Carving
var blocker: Control
var slab := Sprite2D.new()
var relief := Sprite2D.new()
var _count := 0


func _init(host: Control) -> void:
	name = "StoneStage"
	frame = host
	slab.texture = preload("res://assets/ui/level/carve/slab.png")
	slab.scale = Vector2(1695.4, 922.3) / slab.texture.get_size()
	slab.position = Vector2(799.5, 504.35)
	slab.material = ShaderMaterial.new()
	slab.material.shader = preload("res://ui/game/carve/slab.gdshader")
	add_child(slab)
	# 第二击稳定后单独导出的石碑层（不含石屑）。与动画共用原点和缩放。
	relief.texture = preload("res://assets/ui/level/carve/relief.png")
	relief.centered = false
	add_child(relief)
	frame.visibility_changed.connect(_refresh_relief)


func _refresh_relief(count := _count) -> void:
	_count = count
	relief.visible = frame.visible and count > 0
	var steles := count if count > 0 else 3
	slab.material.set_shader_parameter("steles", steles)
	relief.material = _joined(steles)
	if is_instance_valid(intro):
		intro.steles = steles
		intro.get_node("Stone").material = _joined(steles)


## 底图画着三块碑。摆一张、两张时只留这么多块（CHK-1225-103）；三块照原图画
static func _joined(steles: int) -> ShaderMaterial:
	if steles == 3:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/game/carve/steles.gdshader")
	mat.set_shader_parameter("steles", steles)
	return mat


func _ready() -> void:
	get_parent().resized.connect(_fit)
	get_parent().panel.relief_changed.connect(_refresh_relief)
	_refresh_relief(get_parent().panel.carved)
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
	_refresh_relief()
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
