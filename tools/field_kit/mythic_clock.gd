extends RefCounted

# A private RNG never changes the run's loot or combat randomness.
var rng := RandomNumberGenerator.new()
var onset := 0.0
var next_beat := 0.0
var strength := 0.0
var focus := Vector2.ZERO
var echo := false
var eyes := 0.0
var wheel := 0.0
var time := 0.0

func _init() -> void:
	rng.randomize()
	var args := OS.get_cmdline_user_args()
	if "--motion-seed" in args:
		var index := args.find("--motion-seed")+1
		if index < args.size():
			rng.seed = args[index].to_int()
	next_beat = rng.randf_range(0.65,1.35)
	eyes = rng.randf_range(6.5,9.5)
	wheel = rng.randf_range(2.2,4.0)

func advance(t: float) -> void:
	time = t
	# Resolve simultaneous timelines in time order even after a long frame.
	while t >= minf(next_beat,minf(eyes+2.6,wheel+2.4)):
		if eyes+2.6 < next_beat and eyes+2.6 <= wheel+2.4:
			eyes += rng.randf_range(10.0,20.0)
			continue
		if wheel+2.4 < next_beat:
			wheel += rng.randf_range(12.0,18.0)
			continue
		onset = next_beat
		strength = rng.randf_range(0.34,0.54) if echo else rng.randf_range(0.62,0.94)
		# Origins stay inside the central group of cut faces.
		focus = Vector2(rng.randf_range(-0.09,0.09),rng.randf_range(-0.065,0.055))
		echo = not echo and rng.randf() < 0.36
		next_beat += rng.randf_range(0.39,0.56) if echo else rng.randf_range(1.65,3.10)

func apply(mat: ShaderMaterial) -> void:
	if mat.shader == preload("res://tools/field_kit/ruby_sweep.gdshader"):
		mat.set_shader_parameter("seconds",fmod(time,3.0))
		return
	if mat.shader != preload("res://tools/field_kit/mythic.gdshader"):
		# Historical materials retain their own 24 s time base.
		mat.set_shader_parameter("seconds",fmod(time,24.0))
		return
	match mat.get_shader_parameter("kind"):
		0:
			mat.set_shader_parameter("seconds",minf(time-onset,1.0))
			mat.set_shader_parameter("pulse_origin",focus)
			mat.set_shader_parameter("strength",strength)
		3:
			mat.set_shader_parameter("seconds",maxf(time-wheel,0.0))
		4:
			mat.set_shader_parameter("seconds",maxf(time-eyes,0.0))
		_:
			mat.set_shader_parameter("seconds",fmod(time,72.0))
