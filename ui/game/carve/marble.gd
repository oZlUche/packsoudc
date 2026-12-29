extends Node2D
signal revealed
signal finished
var audio := AudioStreamPlayer.new()
@export var shake_pixels := 4.0
const HITS = [.50, 1.66, 2.82]
var time = 0.0
## 这一次留几块碑（CHK-1225-103）
var steles := 3
var backing
var mat = ShaderMaterial.new()
var world = SubViewport.new()
var chips = []
var rng = RandomNumberGenerator.new()


func _ready():
	world.size = Vector2i(1600, 900)
	world.transparent_bg = true
	world.own_world_3d = true
	add_child(world)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 900
	camera.far = 5000
	camera.position.z = 2200
	world.add_child(camera)
	var model = MeshInstance3D.new()
	var slab = PlaneMesh.new()
	slab.orientation = PlaneMesh.FACE_Z
	slab.size = Vector2(1600, 900)
	slab.subdivide_width = 599
	slab.subdivide_depth = 337
	model.mesh = slab
	mat.shader = preload("res://ui/game/carve/stone.gdshader")
	model.material_override = mat
	world.add_child(model)
	var sprite = Sprite2D.new()
	sprite.name = "Stone"
	sprite.centered = false
	sprite.texture = world.get_texture()
	add_child(sprite)
	var dust_layer = Node2D.new()
	dust_layer.name = "Dust"
	add_child(dust_layer)
	dust_layer.draw.connect(dust)
	rng.seed = 3212
	make_blocks()
	rng.state = 4209282277189428692
	for k in 3:
		for j in [92, 86, 210][k]:
			var s = 1 if j % 2 else -1
			var y = rng.randf_range(145, 356) if k == 0 else rng.randf_range(360, 650)
			var x = 800 + s * (222 if j % 5 < 3 else 670) + rng.randf_range(-32, 32)
			var at = HITS[k] + rng.randf_range(.085, .29)
			var r = rng.randf_range(2., 7.)
			var vel = Vector2(s * rng.randf_range(70, 235), rng.randf_range(-90, 16))
			if k == 1:
				vel = Vector2(rng.randf_range(-14, 14), rng.randf_range(10, 55))
			if k == 2:
				x = 800 + (j % 3 - 1) * 443 + rng.randf_range(-134, 134)
				y = rng.randf_range(201, 541)
				at = 2.858 + rng.randf_range(0, .122)
				vel = Vector2(rng.randf_range(-23, 23), rng.randf_range(0, 51))
				r = rng.randf_range(2.7, 7.2) * (1.26 if j % 7 == 0 else 1.)
			if k == 1:
				if j % 3 == 0:
					x = 85 + fmod(j * 113.7, 1430.)
					y = 629. + 54. * sin(j * 3.1)
				at += .07 + .13 * sin(j * 13.9)
				r *= 1.8 if j % 4 else 3.2
				vel.x *= 2.6
			var turn = rng.randf_range(-8, 8)
			if k == 0:
				if j % 4 != 0:
					continue
				vel = Vector2(12. * sin(j), abs(vel.y) * .25)
				turn *= .32
				r *= 1.24
			if k == 1:
				if j % 5 != 0:
					continue
				at = 1.86 + .11 * sin(j * 2.7) + .09
				r *= .8
				vel.x *= .35
				turn *= .4
			var chip = [Vector2(x, y), vel, r, at, turn, k]
			if k == 2:
				chip.append(flake(j))
			chips.append(chip)
	add_crown_chips()
	seek(0.)
	audio.stream = preload("res://assets/ui/level/carve/impact.wav")
	audio.bus = AudioHub.SFX_BUS
	add_child(audio)
	audio.play()


func add_crown_chips():
	# Sample the surviving edge after the first cut, including its local trim time.
	for i in 3:
		var left = [177, 621, 1064][i]
		for j in 17:
			var x = left + int((j + rng.randf_range(.15, .85)) * 21.)
			var edge = crown.get_pixel(x, 0)
			var radius = rng.randf_range(4.4, 8.2) if j % 3 else rng.randf_range(7.5, 10.)
			var start = edge.b - rng.randf_range(.008, .045)
			var pos = Vector2(x, edge.r + radius * .44)
			var speed = Vector2(rng.randf_range(-29, 29), rng.randf_range(20, 88))
			chips.append([pos, speed, radius, start, rng.randf_range(-7, 7), 3, flake(j + i)])
			if j % 2 == i % 2:
				chips.append(
					[pos + Vector2(6, 1), speed * .53, radius * .48, start + .023, rng.randf_range(-9, 9), 3, flake(j + 2)]
				)


func _process(dt):
	# 低帧率下用音轨校时，让每一下凿击跟上声音。
	var next = time + dt
	if audio.playing:
		next = maxf(time, audio.get_playback_position() + AudioServer.get_time_since_last_mix())
	seek(next)


func seek(t):
	var prev = time
	time = t
	var shift = Vector2.ZERO
	for k in 3:
		var u = t - HITS[k]
		if u >= 0 and u < .165:
			shift = (
				Vector2(cos(u * 93) * [-.39, .35, -.48][k], sin(u * 85 + .9) * [.34, .31, 1.][k])
				* shake_pixels
				* exp(-u * 12)
			)
	position = shift
	backing.position = Vector2(799.5, 504.35) + shift
	mat.set_shader_parameter("t", t)
	if $Stone.material != null:
		# 还没凿开的整块石料从多高往下：那里的接缝要融开
		$Stone.material.set_shader_parameter("whole", 0. if t < .6 else 440. if t < 1.85 else 2000.)
	tumble(t)
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if t < 3.2 else SubViewport.UPDATE_DISABLED
	visible = t < 4.05
	if t >= 3.2 and prev < 3.2:
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		$Stone.hide()
		revealed.emit()
	if t >= 4.6 and prev < 4.6:
		finished.emit()
	$Dust.queue_redraw()


## 石屑照三块碑的位置撒。碑少了，两侧的往中间挪，落在留下的碑上
func _gather(x: float) -> float:
	if steles == 2:
		return 221.5 if x < 800. else -221.5
	if steles == 1:
		return 443. if x < 580. else -443. if x > 1021. else 0.
	return 0.


func dust():
	for item in chips:
		var u = time - item[3]
		if u < 0 or u > .75:
			continue
		var p = item[0] + item[1] * u + Vector2(0, 1370 * u * u)
		p.x += _gather(item[0].x)
		var alpha = 1. - smoothstep(.38, .72, u)
		if item[5] == 3:
			alpha = 1. - smoothstep(.3, .58, u)
		if item[5] >= 2:
			draw_flake(item, p, u, alpha)
			continue
		var size = item[2]
		var a = Vector2.from_angle(item[4] * (u + .08)) * size
		var b = a.orthogonal() * .62
		if item[5] > 0:
			var sh = Vector2(1.7, 2.4)
			$Dust.draw_colored_polygon(
				[p - a + sh, p + b + sh, p + a * 1.25 + sh, p - b + sh], Color(.12, .10, .08, .28 * alpha)
			)
		$Dust.draw_colored_polygon([p - a, p + b, p + a * 1.25, p + a * .62 - b, p - b], Color(.91, .89, .86, alpha))
		$Dust.draw_colored_polygon([p - a, p + b, p + a * 1.25, p], Color(.6, .59, .62, alpha))


var blocks = []
var skins = []
var crown = Image.create(1600, 1, false, Image.FORMAT_RGBAF)
var times = [Image.create(1600, 900, false, Image.FORMAT_RF), Image.create(1600, 900, false, Image.FORMAT_RF)]


func emit(st, a, b, c, face = false):
	var normal = (b - a).cross(c - a).normalized()
	if face:
		normal = Vector3.BACK
	for p in [a, b, c]:
		st.set_normal(normal)
		st.set_uv(Vector2((p.x + 800.) / 1600., (450. - p.y) / 900.))
		st.set_uv2(Vector2(float(face), 0))
		st.add_vertex(p)


func xyz(p, z):
	return Vector3(p.x - 800., 450. - p.y, z)


func part(k, start, depth, xy):
	var poly = PackedVector2Array()
	var center = Vector2.ZERO
	for n in range(0, xy.size(), 2):
		var p = Vector2(xy[n], xy[n + 1])
		poly.append(p)
		center += p
	center /= poly.size()
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Four irregular cross sections, with chipped lip and slanted fracture planes.
	var rings = [[], [], [], []]
	var drift = Vector2.from_angle(rng.randf() * TAU) * depth * .15
	for p in poly:
		var r = p - center
		rings[0].append(xyz(center + r * rand_range5(.43, .90), 0))
		rings[1].append(xyz(p, -depth * rand_range5(.07, .26)))
		rings[2].append(xyz(center + r * rand_range5(.77, 1.01) + drift * .52, -depth * rand_range5(.46, .79)))
		rings[3].append(xyz(center + r * rand_range5(.29, .70) + drift, -depth * rand_range5(.84, 1.07)))
	for i in poly.size():
		emit(st, xyz(center, 0), rings[0][i - 1], rings[0][i], true)
		emit(st, xyz(center + drift, -depth * 1.14), rings[3][i - 1], rings[3][i])
		for j in 3:
			var a = rings[j][i - 1]
			var b = rings[j][i]
			var u = rings[j + 1][i - 1]
			var v = rings[j + 1][i]
			if a.distance_squared_to(v) < b.distance_squared_to(u):
				emit(st, a, b, v)
				emit(st, a, v, u)
			else:
				emit(st, a, b, u)
				emit(st, b, v, u)
	# Keep the fractional edge height separate from the discrete release time.
	if k == 0 and poly[0].y == 106 and poly[1].y == 106 and poly[2].y < 145:
		for i in range(2, poly.size() - 1):
			var left = poly[i + 1]
			var right = poly[i]
			for x in range(roundi(left.x), roundi(right.x)):
				var h = lerpf(left.y, right.y, inverse_lerp(left.x, right.x, x + .5))
				var trim = 1.968 + .048 * sin(x * .047) + .023 * sin(x * .108) + .012 * cos(x * .021)
				crown.set_pixel(x, 0, Color(h, start, trim))
	# Rasterize this exact fracture into the stone's two release-time channels.
	for y in range(int(poly[0].y) - 300, mini(900, int(center.y) + 360)):
		if y < 0:
			continue
		var xs = []
		for j in poly.size():
			var a = poly[j - 1]
			var b = poly[j]
			if (a.y > y + .5) != (b.y > y + .5):
				xs.append(roundi(a.x + (b.x - a.x) * (y + .5 - a.y) / (b.y - a.y)))
		xs.sort()
		for q in range(0, xs.size(), 2):
			times[k].fill_rect(Rect2i(xs[q], y, xs[q + 1] - xs[q], 1), Color(start, 0, 0))
	var obj = MeshInstance3D.new()
	obj.mesh = st.commit()
	obj.material_override = skins[k]
	world.add_child(obj)
	var s = signf(center.x - 800) if center.x != 800 else 1.
	var anchor = xyz(center, -depth * .44)
	blocks.append(
		[
			obj,
			start,
			anchor,
			s,
			rand_range5(1.7, 3.8),
			rand_range5(590., 870.) if abs(center.x - 800) < 350 else rand_range5(310., 510.),
			rand_range5(-1.6, 1.6),
			k
		]
	)


func rand_range5(a, b):
	return rng.randf_range(a, b)


func make_blocks():
	for k in 2:
		var skin = ShaderMaterial.new()
		skin.shader = preload("res://ui/game/carve/shard.gdshader")
		skins.append(skin)
	# Split the upper waste on both sides of each half-carved tablet.
	# 原石左上倒角为 x + y = 175。切面向外多盖一像素，避免扫描线取整漏掉斜边。
	part(0, .616, 119, [43, 131, 68, 106, 177, 106, 177, 195, 126, 207, 102, 246, 43, 222])
	part(0, .736, 87, [43, 222, 102, 246, 126, 207, 177, 195, 177, 338, 148, 355, 98, 379, 43, 363])
	part(0, .67, 134, [1421, 106, 1531, 106, 1557, 132, 1557, 284, 1520, 262, 1487, 273, 1421, 216])
	part(0, .61, 104, [1421, 216, 1487, 273, 1520, 262, 1557, 284, 1557, 379, 1492, 358, 1421, 354])
	part(0, .63, 93, [535, 106, 621, 106, 621, 180, 589, 207, 535, 164])
	part(0, .712, 101, [535, 164, 589, 207, 621, 180, 619, 355, 589, 384, 549, 356, 535, 308])
	part(0, .735, 108, [979, 106, 1064, 106, 1064, 277, 1016, 242, 979, 259])
	part(0, .663, 76, [979, 259, 1016, 242, 1064, 277, 1064, 332, 1020, 369, 979, 341])
	# Shared slant cuts, with broad and pointed ends alternating independently.
	var caps = [
		[
			[177, 207, 323, 344, 465, 535],
			[177, 261, 274, 401, 419, 535],
			[136, 140, 139, 133, 132, 136],
			[88, 103, 124, 80, 109]
		],
		[
			[621, 704, 725, 837, 868, 961, 979],
			[621, 644, 786, 801, 913, 925, 979],
			[136, 138, 132, 133, 140, 139, 136],
			[74, 115, 98, 129, 84, 66]
		],
		[
			[1064, 1082, 1192, 1240, 1354, 1421],
			[1064, 1132, 1151, 1304, 1321, 1421],
			[136, 133, 134, 141, 139, 136],
			[77, 100, 136, 95, 115]
		]
	]
	for cap in caps:
		var top = cap[0]
		var bottom = cap[1]
		var h = cap[2]
		for i in cap[3].size():
			var mid = lerpf(bottom[i], bottom[i + 1], .46)
			var notch = lerpf(h[i], h[i + 1], .46) + rand_range5(-3., 2.)
			part(
				0,
				rand_range5(.594, .726),
				cap[3][i],
				[top[i], 106, top[i + 1], 106, bottom[i + 1], h[i + 1], mid, notch, bottom[i], h[i]]
			)
	rng.state = -6382409251157965488
	part(1, 1.943, 84.2, [54.99, 490.79, 43.0, 491.14, 43, 363, 98, 379, 177, 338, 177.0, 410.44])
	part(1, 1.881, 91.4, [54.99, 490.79, 177.0, 410.44, 177, 535, 162.81, 551.51])
	part(1, 1.845, 70.6, [43.0, 491.14, 54.99, 490.79, 162.81, 551.51, 128, 592, 43, 653])
	part(1, 1.857, 67.2, [535.0, 488.95, 535, 308, 589, 384, 619, 355, 622.06, 483.69])
	part(1, 1.855, 68.2, [535.0, 488.95, 622.06, 483.69, 624, 565, 590, 646, 535, 582])
	part(1, 1.933, 86.0, [979.0, 452.52, 979, 341, 1020, 369, 1064, 332, 1064.0, 418.31])
	part(1, 1.885, 64.2, [979.0, 503.94, 979.0, 452.52, 1064.0, 418.31, 1064.0, 538.99])
	part(1, 1.845, 70.7, [979.0, 503.94, 1064.0, 538.99, 1064, 585, 1018, 623, 979, 548])
	part(1, 1.973, 77.5, [1421, 354, 1492, 358, 1557, 379, 1557.0, 437.56, 1445.34, 507.49, 1422.03, 513.99, 1421, 513])
	part(1, 1.883, 69.9, [1445.34, 507.49, 1557.0, 437.56, 1557.0, 556.34])
	part(1, 1.865, 50.6, [1445.34, 507.49, 1557.0, 556.34, 1557, 644, 1422.03, 513.99])
	part(1, 1.795, 130.0, [43, 650, 121.87, 613.75, 247.0, 780.12, 230.1, 887.0, 69, 887, 43, 860])
	part(1, 1.841, 130.0, [247.0, 780.12, 121.87, 613.75, 167, 593, 347, 640, 409.77, 627.77])
	part(1, 1.775, 130.0, [247.0, 780.12, 409.77, 627.77, 421.27, 625.53, 524.46, 859.66, 520.66, 887.0, 230.1, 887.0])
	part(1, 1.890, 130.0, [524.46, 859.66, 421.27, 625.53, 501, 610, 741.56, 672.23])
	part(1, 1.715, 130.0, [524.46, 859.66, 741.56, 672.23, 760, 677, 766.24, 675.83, 846.96, 887.0, 520.66, 887.0])
	part(1, 1.763, 130.0, [766.24, 675.83, 968.69, 637.82, 1059.97, 813.86, 1046.65, 887.0, 846.96, 887.0])
	part(1, 1.912, 130.0, [1059.97, 813.86, 968.69, 637.82, 1037, 625, 1220, 647, 1247.79, 637.0])
	part(1, 1.744, 130.0, [1059.97, 813.86, 1247.79, 637.0, 1289.25, 622.1, 1380.07, 887.0, 1046.65, 887.0])
	part(1, 1.882, 130.0, [1289.25, 622.1, 1448, 565, 1557, 641, 1557, 850, 1529, 887, 1380.07, 887.0])
	mat.set_shader_parameter("crown_map", ImageTexture.create_from_image(crown))
	mat.set_shader_parameter("release_map", ImageTexture.create_from_image(times[0]))
	mat.set_shader_parameter("foot_map", ImageTexture.create_from_image(times[1]))
	times.clear()


func tumble(t):
	for b in blocks:
		var obj = b[0]
		var u = t - b[1]
		obj.visible = u >= 0 and u < .94
		if not obj.visible:
			continue
		u = maxf(u, 0)
		var upper = b[7] == 0
		var size = clampf(-b[2].z / 58., .25, 1.)
		var glide = 1. - exp(-5. * u)
		# The upper chips have farther to travel before they clear the base.
		var speed = 1190. + 87. * b[6] if upper else 890. + 56. * b[6]
		var sliver = upper and b[2].y > 296
		if sliver:
			speed = 1310. + 93. * b[6] + 74. * cos(b[2].x * .62)
		var travel = (u - glide / 5.) * speed
		var ledge = 365. + b[2].y * .35 if upper else 125. + size * 46.
		var free = maxf(0., travel - ledge) / (1190. if upper else 890.)
		var drop = travel + free * free * 970.
		var lean = glide * .105 + free * .33
		var rot = Basis.from_euler(Vector3(lean * (.92 + .19 * b[6]), lean * sin(b[5]), lean * b[6] * .42))
		if sliver:
			rot = Basis.from_euler(
				Vector3(
					(.61 + .13 * b[6]) * glide, .29 * glide * sin(b[5]), .46 * sin(b[2].x * .24) * smoothstep(.015, .38, u)
				)
			)
		var shift = Vector3(sin(b[4] * 6.) * glide * 11., -drop, 4. + glide * 54. + free * 66.)
		if sliver:
			shift.z += glide * 64.
		obj.transform = Transform3D(rot, b[2] - rot * b[2] + shift)


# Uneven fracture rim and two offset peaks, rotated in three dimensions.
func flake(index):
	var rim = []
	var count = [3, 5, 4, 4, 6][index % 5]
	var stretch = rng.randf_range(.52, .96)
	var depth = rng.randf_range(.43, .88)
	for i in count:
		var theta = TAU * (i + rng.randf_range(-.12, .12)) / count
		rim.append(Vector3(cos(theta), stretch * sin(theta), 0) * rng.randf_range(.81, 1.22))
	var faces = []
	for i in count:
		faces.append([rim[i - 1], rim[i], Vector3(.14, -.12, depth)])
		faces.append([rim[i], rim[i - 1], Vector3(-.21, .07, -depth * .79)])
	return [faces, Vector3(rng.randf_range(-.7, .7), rng.randf_range(-.6, .6), rng.randf() * TAU), rng.randf_range(-5., 5.)]


func draw_flake(item, p, u, alpha):
	var data = item[6]
	var rot = Basis.from_euler(data[1] + Vector3(data[2], item[4] * .54, item[4] * .64) * u)
	var radius = item[2]
	var light = Vector3(-.47, -.74, .61).normalized()
	var shadow = PackedVector2Array()
	var faces = []
	for tri in data[0]:
		var a = rot * tri[0]
		var b = rot * tri[1]
		var c = rot * tri[2]
		var n = (b - a).cross(c - a).normalized()
		if n.z <= .012:
			continue
		var pts = PackedVector2Array()
		for v in [a, b, c]:
			var q = Vector2(v.x, v.y) * radius
			pts.append(q)
			shadow.append(q + Vector2(.44, .62) * radius)
		var shade = smoothstep(-.64, .94, n.dot(light))
		faces.append([pts, Color(.45, .46, .49).lerp(Color(1., .98, .91), shade)])
	if time >= 3.2 and p.y < 566 and abs(p.x - 800. - 443. * round((p.x - 800.) / 443.)) < 152:
		alpha *= lerpf(.18, 1., smoothstep(545., 566., p.y))
	$Dust.draw_set_transform(p)
	var hull = Geometry2D.convex_hull(shadow)
	if hull.size() > 3:
		hull.resize(hull.size() - 1)
		$Dust.draw_colored_polygon(hull, Color(.19, .16, .13, .24 * alpha))
	for face in faces:
		$Dust.draw_colored_polygon(face[0], Color(face[1], alpha))
	$Dust.draw_set_transform(Vector2.ZERO)
