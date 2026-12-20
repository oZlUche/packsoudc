extends RefCounted

# 将原始形状顺时针旋转 r 次，每次 (-y,x) 后按最小 x,y 归一化
static func _rotated(raw: Array, r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for v in raw:
		out.append(v as Vector2i)
	for _i in range(r):
		var tmp: Array[Vector2i] = []
		var mn := Vector2i(1 << 30, 1 << 30)
		for c in out:
			var n := Vector2i(-c.y, c.x)
			tmp.append(n)
			mn = Vector2i(mini(mn.x, n.x), mini(mn.y, n.y))
		out = []
		for n in tmp:
			out.append(n - mn)
	return out

# 归一化形状的包围盒最大坐标
static func _max_of(cells: Array[Vector2i]) -> Vector2i:
	var mx := Vector2i.ZERO
	for c in cells:
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	return mx

static func plan(raw: Array, initial: int, grab: Vector2i, steps: Array, mouse: Vector2, layer_pos: Vector2, source_px: float, grid_pos: Vector2, grid_px: float, size: Vector2i, on_grid: bool) -> Dictionary:
	var rot: int = posmod(initial, 4)
	var grip: Vector2i = grab
	var shape: Array[Vector2i] = _rotated(raw, rot)
	for s in steps:
		var d: int = signi(int(s))
		if d == 0:
			continue
		rot = posmod(rot + d, 4)
		shape = _rotated(raw, rot)
		# 将上一个抓点逐轴夹入新包围盒（可能落在空洞，不旋转抓点）
		var mx := _max_of(shape)
		grip = Vector2i(clampi(grip.x, 0, mx.x), clampi(grip.y, 0, mx.y))
	var res := {"rot": rot, "grip": grip}
	if not on_grid:
		# 离开两个棋盘：跟随鼠标，使用源像素尺寸
		res["anchor"] = mouse - layer_pos - (Vector2(grip) + Vector2(0.5, 0.5)) * source_px
		res["px"] = source_px
		res["origin"] = Vector2i.ZERO
		res["cells"] = []
		res["valid"] = false
		return res
	# 在网格上：原点 = 鼠标所在格 - 抓点，不夹取原点
	var origin: Vector2i = Vector2i(((mouse - grid_pos) / grid_px).floor()) - grip
	var cells: Array[Vector2i] = []
	var valid := true
	for c in shape:
		var a: Vector2i = origin + c
		cells.append(a)
		if a.x < 0 or a.y < 0 or a.x >= size.x or a.y >= size.y:
			valid = false
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	res["anchor"] = grid_pos - layer_pos + Vector2(origin) * grid_px
	res["px"] = grid_px
	res["origin"] = origin
	res["cells"] = cells
	res["valid"] = valid
	return res
