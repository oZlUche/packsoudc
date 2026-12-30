## 信仰质变。两幅布共用一张网格，主纹随布纹一起卷入束口。
extends Node2D
const SX = 224
const SY = 100
const SETTLED = 3.2
const PALETTES = {
	"sun": ["401c06", "b75a0a", "f9ae3a", "ffdc79"],
	"earth": ["301b17", "905639", "db9a65", "ffe1a0"],
	"nature": ["0b2822", "287554", "89bc68", "ffe490"],
	"brute": ["310e19", "a22324", "f46039", "ffca73"],
	"skill": ["0e1e37", "30558e", "86b3ce", "f4edd4"],
	"hunt": ["0c1c24", "176360", "53a697", "f7d8a1"],
	"church": ["221437", "63418a", "b693d2", "ffe298"]
}

static var mesh: ArrayMesh
var panels: Array[ShaderMaterial] = []
var cords: Array[Binding] = []
var elapsed := 0.0
var blocker: Control
var audio := AudioStreamPlayer.new()
var key: String
var _wide: bool


func _init(faith: StringName, pick: String, wide: bool) -> void:
	_wide = wide
	name = "FaithVeil"
	key = pick
	add_child(audio)     # 一建就挂上：不放动画的那次也跟着一起收掉
	var colors: Array = PALETTES[faith]
	var motif: Texture2D = load("res://assets/ui/level/veil/%s.svg" % faith)
	if mesh == null:
		mesh = _mesh()
	for side in [-1, 1]:
		var leaf = MeshInstance2D.new()
		leaf.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		leaf.mesh = mesh
		leaf.texture = preload("res://assets/ui/level/veil/closed.png")
		var m = ShaderMaterial.new()
		m.shader = preload("res://ui/game/veil/cloth.gdshader")
		m.set_shader_parameter("emblem", motif)
		for j in 4:
			m.set_shader_parameter(["dark", "base", "light", "thread"][j], Color(colors[j]))
		m.set_shader_parameter("side", float(side))
		leaf.material = m
		add_child(leaf)
		panels.append(m)
		var rope = Binding.new()
		if wide:
			rope.pin_x = 60.0
		rope.position.x = 1747 if side > 0 else 0
		rope.scale.x = -side
		add_child(rope)
		cords.append(rope)


static func _mesh() -> ArrayMesh:
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	var xy = PackedVector2Array()
	var idx = PackedInt32Array()
	for x in range(SX + 1):
		for y in range(SY + 1):
			xy.append(Vector2(float(x) / SX, float(y) / SY))
			if x < SX and y < SY:
				var k = x * (SY + 1) + y
				var j = k + SY + 1
				idx.append_array(PackedInt32Array([k, k + 1, j, j, k + 1, j + 1]))
	a[Mesh.ARRAY_VERTEX] = xy
	a[Mesh.ARRAY_TEX_UV] = xy
	a[Mesh.ARRAY_INDEX] = idx
	var plane = ArrayMesh.new()
	plane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	plane.custom_aabb = AABB(Vector3(-10, -10, -1), Vector3(1770, 930, 2))
	return plane


func _ready() -> void:
	get_parent().resized.connect(_fit)
	_fit()
	set_process(false)
	set_process_input(false)
	_sample(SETTLED)


func _fit() -> void:
	scale = get_parent().size / Vector2(1747, 900)


func play() -> void:
	z_index = 60
	_sample(0.)
	audio.stream = preload("res://assets/ui/level/veil/veil.wav")
	audio.bus = AudioHub.SFX_BUS
	audio.play()
	blocker = Control.new()
	blocker.name = "SkipVeil"
	get_parent().get_parent().add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.gui_input.connect(_skip)
	set_process_input(true)
	set_process(true)


func _process(delta: float) -> void:
	if blocker != null and _covered():     # 帷幕画在很前面：上面开了背包、引导这类窗就直接收好，不压在它们上头
		finish()
		return
	elapsed += delta
	_sample(elapsed)
	if elapsed >= 1.96 and blocker != null:
		_release()
	if elapsed >= SETTLED:
		set_process(false)


func _skip(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		blocker.accept_event()
		finish()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_accept") or not is_visible_in_tree():
		return
	if not _covered():
		get_viewport().set_input_as_handled()
		finish()


func _covered() -> bool:
	var top := ModalFocus.top_in(get_viewport())
	return top != null and not top.is_ancestor_of(self)


func _release() -> void:
	# 收束后帷幕退到卡牌之后，给多排选牌和悬浮说明让位。
	z_index = 0
	set_process_input(false)
	if is_instance_valid(blocker):
		blocker.hide()
		blocker.queue_free()
		blocker = null


func finish() -> void:
	_release()
	audio.stop()
	set_process(false)
	_sample(SETTLED)


func _sample(time: float) -> void:
	for i in 2:
		var dt = time - .235 - (2 * i - 1) * .012
		var draw_amount = smoothstep(0., 1.54, dt)
		var tighten = .68 * draw_amount + .32 * smoothstep(1.09, 1.68, dt)
		var recoil = maxf(0, dt - 1.68)
		var radius = 136. - 74. * tighten - 3. * sin(18. * recoil) * exp(-9. * recoil)
		var grip = lerpf(873.5, 264., draw_amount) + radius - 136.
		panels[i].set_shader_parameter("grip", grip)
		panels[i].set_shader_parameter("tension", tighten)
		panels[i].set_shader_parameter("seconds", time)
		# 多排开局将布与绳一起收至外柱，避免切回背景层时遮住外侧卡牌。
		if _wide:
			var gather := 0.60 * smoothstep(0.5, 1.58, dt)
			panels[i].set_shader_parameter("gather_amount", gather)
			grip = lerpf(grip, 36.0, gather)
		cords[i].update_loop(dt, grip, tighten)


class Binding:
	extends Node2D
	var pin_x := 119.0
	var length_x: float
	var slack: float
	var t: float

	func update_loop(dt, grip, tension):
		t = dt
		length_x = grip - 5. + 7. * tension
		slack = 1. - tension
		queue_redraw()

	func braid(pts: PackedVector2Array, r: float, travel: float):
		draw_polyline(pts, Color("55270a"), r + 3, true)
		draw_polyline(pts, Color("b26a19"), r, true)
		var curve = Curve2D.new()
		for q in pts:
			curve.add_point(q)
		var n = curve.get_baked_length()
		var s = fposmod(travel, 8.)
		while s < n:
			var a = curve.sample_baked(s)
			var tangent = (
				(curve.sample_baked(minf(n, s + 1)) - curve.sample_baked(maxf(s - 1, 0)))
				. normalized()
			)
			var normal = Vector2(-tangent.y, tangent.x)
			var v = (normal * .69 + tangent * .52) * r * .48
			draw_line(a - v, a + v, Color("f4b745"), 6, true)
			draw_line(a - v, a + v * .45, Color("ffe395"), 2.6, true)
			s += 8.

	func _draw():
		# The visible strand turns behind the free edge. Both halves start below the emblem.
		var fall = maxf(0, t - 1.35)
		var pin_y = 450.
		var drop = 21. + 191. * pow(1. - smoothstep(0., 1.18, t), 1.2)
		var sag = 5. + 97. * pow(slack, 1.5)
		var run = PackedVector2Array()
		for j in 81:
			var f = j / 80.
			var arc = 4. * f * (1. - f)
			run.append(Vector2(lerpf(pin_x, length_x, f), pin_y + drop * f + sag * arc))
		draw_polyline(run, Color(0.16, 0.055, 0.01, .38), 19., true)
		braid(run, 10., length_x - 874.)
		draw_circle(run[-1], 5., Color("844212"))
		draw_circle(run[-1] + Vector2(-1, -1), 3., Color("e1a548"))
		var pin = Vector2(pin_x, pin_y)
		draw_circle(pin, 13, Color("643512"))
		draw_circle(pin, 10, Color("ce842d"))
		draw_circle(pin + Vector2(-2, -2), 6, Color("ffd474"))
		var free = PackedVector2Array()
		for j in 18:
			var f = j / 17.
			var swing = sin(15. * fall) * exp(-4. * fall)
			free.append(
				pin + Vector2(-8. * f + f * f * (25. * swing + 3.), (23. + 65. * (1. - slack)) * f)
			)
		braid(free, 8., 65. * (1. - slack))
		var tip = free[-1]
		draw_colored_polygon(
			PackedVector2Array(
				[
					tip + Vector2(-4, 0),
					tip + Vector2(4, 0),
					tip + Vector2(10, 24),
					tip + Vector2(-10, 24)
				]
			),
			Color("bf7821")
		)
		for j in range(-2, 3):
			draw_line(tip, tip + Vector2(j * 4, 23), Color("f5bd59"), 2, true)
		draw_circle(tip, 7, Color("73411b"))
		draw_circle(tip, 5, Color("ffc75a"))
