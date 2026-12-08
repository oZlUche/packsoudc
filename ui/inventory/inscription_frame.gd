## Transparent frame artwork. All measurements use half-resolution source pixels.
extends RefCounted

const ART := [
	preload("res://assets/ui/tip/inscriptions/clay.png"),
	preload("res://assets/ui/tip/inscriptions/hide.png"),
	preload("res://assets/ui/tip/inscriptions/mosaic.png"),
	preload("res://assets/ui/tip/inscriptions/marble.png"),
	preload("res://assets/ui/tip/inscriptions/laurel.png"),
	preload("res://assets/ui/tip/inscriptions/ribbon.png"),
]
# Left corner end, rail end, shoulder end and header height.
const CUTS := [
	Vector4(11, 86, 114, 42), Vector4(14, 66, 125, 44),
	Vector4(22, 40, 99, 37), Vector4(17, 78, 119, 38),
	Vector4(20, 48, 131, 47), Vector4(20, 94, 125, 37),
]
# First and last clear rows inside the painted title rails, in source units.
const FACE_Y := [Vector2(7, 36), Vector2(8, 35), Vector2(6, 31),
	Vector2(4, 33), Vector2(5, 38), Vector2(6, 31)]
const RAIL_HEIGHT := 8
const TITLE_PADDING := 5
const MIN_HEADER_HEIGHT := 48
const HEADER_END := 3

# Height of the bottom corners in each full-height source illustration.
const FOOT_HEIGHT := [15, 18, 25, 19, 26, 27]
# Favorite ribbon attachment in source units: distance from right edge, underside of upper rail.
const FLAG_SEATS := [Vector2(7, 24), Vector2(9, 24), Vector2(9, 28),
	Vector2(13, 29), Vector2(13, 33), Vector2(12, 25)]
# Matching start/end cross-sections on the side rails, measured in source texels.
const SIDE_REPEAT := [Vector2(160,15), Vector2(100,24.5), Vector2(274,29),
	Vector2(176,28), Vector2(146,29), Vector2(120,4)]
# Horizontal repeats, measured in full-resolution texels. The top rail between
# the corner and the shoulder and the bottom rail between the corners are
# drawn by repeating whole periods, never by widening the art. 0 = no repeat.
# Plain runs (copper bar, the ribbon's straight bands) take any short period.
const TOP_PERIOD := [60.0, 45.0, 30.0, 28.0, 31.0, 4.0]
const FOOT_PERIOD := [20.0, 70.0 / 3.0, 24.0, 24.0, 30.0, 4.0]
# First repeatable texel of each rail, past the painted corner piece, in source
# units; 0 = the corner cut itself.
const TOP_START := [15.0, 0.0, 0.0, 0.0, 0.0, 43.0]
# Last repeatable texel of the top rail in source units; 0 = the rail end cut.
const TOP_END := [0.0, 0.0, 0.0, 0.0, 0.0, 82.5]
const FOOT_START := [15.0, 0.0, 0.0, 0.0, 0.0, 25.5]
# Half-width of the motif in the middle of the bottom rail that is never repeated.
const FOOT_KEEP := [0.0, 10.0, 12.0, 20.0, 20.0, 41.0]
var side_sampling := Vector4.ZERO
# Source start, source end, period and drawn count, all in full-resolution texels.
var top_fold := Vector4.ZERO
var foot_fold := Vector4.ZERO
var _rail_fold_start := 0.0
var _rail_fold_end := 0.0
var _foot_fold_start := 0.0
var _foot_fold_end := 0.0
var _rail_start_target := 0.0
var _foot_start_target := 0.0
var flag_seat := Vector2.ZERO
## Extra window height (px) that makes the side rails a whole number of periods.
var height_slack := 0.0
static var silhouettes := {}
var texture: Texture2D
var source_x: PackedFloat32Array
var source_y: PackedFloat32Array
var target_x: PackedFloat32Array
var target_y: PackedFloat32Array
var outline := PackedVector2Array()

# Columns follow the two curved joins. Each column has a top rail, face,
# bottom rail, body and foot. Cache the mesh while the tooltip is stationary.
var _uv_columns := PackedFloat32Array()
var _vertices := PackedVector2Array()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()
var _rail_target := 0.0
var _foot_target := 0.0


func layout(tier: int, size: Vector2, title_width: float, title_bottom: float) -> void:
	texture = ART[tier]
	var extent := texture.get_size() / 2.0
	var cuts: Vector4 = CUTS[tier]
	var header := maxf(MIN_HEADER_HEIGHT, title_bottom)
	# A wrapped title needs more height, but its shoulder pieces must still
	# leave room for the widest line and a visible rail on each side.
	var face := clampf(title_width / 2 + TITLE_PADDING, 6, size.x / 2 - 12)
	var free := size.x / 2 - face
	var bend := minf(12 + header * 0.32, free * 0.38)
	# Whole top-rail periods that may be repeated or dropped; the rest of the
	# corner, rail and shoulder is drawn at one uniform scale.
	var top_period: float = TOP_PERIOD[tier] / 2.0
	_rail_fold_start = maxf(cuts.x, TOP_START[tier])
	var top_end: float = TOP_END[tier] if TOP_END[tier] > 0 else cuts.y
	var fold_len := floorf((top_end - _rail_fold_start) / top_period) * top_period if top_period > 0 else 0.0
	var fixed_len := cuts.z - fold_len
	# One uniform scale for the whole frame, chosen so the bottom rail holds a
	# whole number of periods between the corners: nothing is widened. The art
	# is never drawn larger than painted, and shrinks by less than one period.
	var fit := (free - bend - 2) / fixed_len
	var foot_period: float = FOOT_PERIOD[tier] / 2.0
	var half_src := extent.x / 2
	_foot_fold_start = maxf(cuts.x, FOOT_START[tier])
	var foot_len := floorf((half_src - _foot_fold_start - FOOT_KEEP[tier] / 2.0) / foot_period) * foot_period
	_foot_fold_end = _foot_fold_start + foot_len
	var fixed_foot := _foot_fold_start + half_src - _foot_fold_end
	var scale := minf(1.0, fit)
	var foot_count := 0
	if foot_len > 0:
		foot_count = maxi(1, ceili((size.x / 2 / scale - fixed_foot) / foot_period - 0.001))
		while size.x / 2 / (fixed_foot + foot_count * foot_period) > fit and foot_count < 1000:
			foot_count += 1
		scale = size.x / 2 / (fixed_foot + foot_count * foot_period)
	var spare := maxf(0.0, free - bend - fixed_len * scale)
	var repeats := floori(spare / (top_period * scale)) if top_period > 0 else 0
	var seat: Vector2 = FLAG_SEATS[tier]
	var corner := cuts.x * scale
	_rail_start_target = _rail_fold_start * scale
	var rail_end := _rail_start_target + repeats * top_period * scale
	var join := rail_end + (cuts.y - _rail_fold_start - fold_len) * scale
	var shoulder := (cuts.z - cuts.y) * scale
	_rail_fold_end = _rail_fold_start + fold_len
	top_fold = Vector4(_rail_fold_start * 2, _rail_fold_end * 2, TOP_PERIOD[tier], repeats if fold_len > 0 else 0)
	source_x = _mirrored(extent.x, cuts.x, cuts.y, cuts.z)
	# Whatever whole periods cannot fill widens the plain title plate instead.
	target_x = _mirrored(size.x, corner, join, join + shoulder + bend)
	_rail_target = rail_end
	var clear: Vector2 = FACE_Y[tier]
	source_y = PackedFloat32Array([0, clear.x, clear.y, cuts.w, extent.y - FOOT_HEIGHT[tier], extent.y])
	target_y = PackedFloat32Array([0, clear.x * scale, header - (cuts.w - clear.y) * scale, header, size.y - FOOT_HEIGHT[tier] * scale, size.y])
	# Bottom rail: repeat whole periods between the corners, keep the middle motif.
	_foot_start_target = _foot_fold_start * scale
	_foot_target = size.x / 2 - (half_src - _foot_fold_end) * scale
	foot_fold = Vector4(_foot_fold_start * 2, _foot_fold_end * 2, FOOT_PERIOD[tier], foot_count if foot_len > 0 else 0)
	var outer_top := (header - cuts.w * scale) * 0.5
	var repeat: Vector2 = SIDE_REPEAT[tier]
	var body_start := source_y[3] * 2
	var body_end := source_y[4] * 2
	var drawn_span := (target_y[4] - outer_top - cuts.w * scale) * 2 / scale
	var exact := (drawn_span - (body_end - body_start)) / repeat.y
	var count := roundi(exact)
	# Height the window still needs so the side rails end on a whole period.
	height_slack = (ceilf(exact - 0.001) - exact) * repeat.y * scale / 2
	count = maxi(count, -floori((body_end - body_start - 1) / repeat.y))
	side_sampling = Vector4(body_start, body_end, repeat.x, repeat.y * count)
	flag_seat = Vector2(size.x - seat.x * scale, outer_top + seat.y * scale)
	_build_mesh(extent, outer_top, scale, bend)
	if not silhouettes.has(tier):
		var mask := BitMap.new()
		mask.create_from_image_alpha(texture.get_image(), 0.45)
		var loops := mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 1.5)
		var largest := PackedVector2Array()
		var area := 0.0
		for loop in loops:
			var bounds := Rect2(loop[0], Vector2.ZERO)
			for point in loop:
				bounds = bounds.expand(point)
			if bounds.get_area() > area:
				largest = loop
				area = bounds.get_area()
		silhouettes[tier] = largest
	# Trace the same mesh as the art, including intermediate points on
	# long straight source edges which become curves in screen space.
	var loop: PackedVector2Array = silhouettes[tier]
	outline.clear()
	for i in loop.size():
		var a := loop[i] / 2
		var b := loop[(i + 1) % loop.size()] / 2
		var times := PackedFloat32Array([0])
		_add_crossings(times, a.x, b.x, _uv_columns)
		_add_crossings(times, a.y, b.y, source_y)
		times.sort()
		for t in times:
			outline.append(_project(a.lerp(b, t)))
	if not outline.is_empty():
		outline.append(outline[0])


func _build_mesh(extent: Vector2, outer_top: float, scale: float, bend: float) -> void:
	_uv_columns.clear()
	_vertices.clear()
	_uvs.clear()
	_indices.clear()
	var shoulder_end := target_x[3] - bend
	var half_uv := extent.x / 2
	# Borrow only the flat portion of the texture for the new rising and
	# falling edges. All painted joins before it are rendered at one scale.
	var bend_uv_end := lerpf(source_x[3], half_uv, 0.5)
	var half_columns := PackedFloat32Array([0, source_x[1], source_x[2], source_x[3]])
	var steps := maxi(4, ceili(bend / 2))
	for step in range(1, steps + 1):
		half_columns.append(lerpf(source_x[3], bend_uv_end, float(step) / steps))
	# The ends of the repeated rails need their own columns.
	for extra in [_rail_fold_start, _rail_fold_end, _foot_fold_start, _foot_fold_end]:
		if extra > source_x[1] and extra < half_uv and not half_columns.has(extra):
			half_columns.append(extra)
	half_columns.sort()
	_uv_columns.append_array(half_columns)
	for i in range(half_columns.size() - 1, -1, -1):
		_uv_columns.append(extent.x - half_columns[i])

	var left_src := PackedFloat32Array([0, source_x[1], source_x[2], source_x[3], bend_uv_end, half_uv])
	var left_dst := PackedFloat32Array([0, target_x[1], target_x[2], shoulder_end, target_x[3], target_x[7] / 2])
	if _rail_fold_end > _rail_fold_start:
		left_src.insert(2, _rail_fold_end)
		left_dst.insert(2, _rail_target)
		if _rail_fold_start > source_x[1]:
			left_src.insert(2, _rail_fold_start)
			left_dst.insert(2, _rail_start_target)
	var foot_src := PackedFloat32Array([0, source_x[1], _foot_fold_start, _foot_fold_end, half_uv])
	var foot_dst := PackedFloat32Array([0, target_x[1], _foot_start_target, _foot_target, target_x[7] / 2])
	if _foot_fold_start <= source_x[1]:
		foot_src.remove_at(2)
		foot_dst.remove_at(2)
	for column in _uv_columns.size():
		var u := _uv_columns[column]
		var left := minf(u, extent.x - u)
		var x := _map(left, left_src, left_dst)
		var t := clampf((x - shoulder_end) / bend, 0, 1)
		# Cubic Hermite curve with horizontal tangents at both ends.
		var blend := t * t * (3 - 2 * t)
		var slope := 6 * t * (1 - t) / bend
		var body_x := _map(left, foot_src, foot_dst) if left > source_x[1] else x
		if u > half_uv:
			x = target_x[7] - x
			body_x = target_x[7] - body_x
		var top_inner := outer_top + source_y[1] * scale
		var lower_inner := outer_top + source_y[2] * scale
		var top := lerpf(top_inner, target_y[1], blend)
		var lower := lerpf(lower_inner, target_y[2], blend)
		# Correct the vertical cross section for the tangent so a sloping
		# strip keeps its apparent thickness measured across the curve.
		var top_depth := source_y[1] * scale * Vector2(1, slope * (target_y[1] - top_inner)).length()
		var lower_depth := (source_y[3] - source_y[2]) * scale * Vector2(1, slope * (target_y[2] - lower_inner)).length()
		var heights := PackedFloat32Array([top - top_depth, top, lower, lower + lower_depth, target_y[4], target_y[5]])
		for row in source_y.size():
			_vertices.append(Vector2(x if row <= HEADER_END else body_x, heights[row]))
			_uvs.append(Vector2(u, source_y[row]) / extent)
			if column > 0 and row > 0:
				var d := _vertices.size() - 1
				var b := d - source_y.size()
				_indices.append_array(PackedInt32Array([b - 1, d - 1, d, b - 1, d, b]))


static func _add_crossings(times: PackedFloat32Array, a: float, b: float, cuts: PackedFloat32Array) -> void:
	if not is_equal_approx(a, b):
		for cut in cuts:
			if cut > minf(a, b) and cut < maxf(a, b):
				times.append((cut - a) / (b - a))


func _project(p: Vector2) -> Vector2:
	var c := clampi(_uv_columns.bsearch(p.x) - 1, 0, _uv_columns.size() - 2)
	var r := clampi(source_y.bsearch(p.y) - 1, 0, source_y.size() - 2)
	var x := inverse_lerp(_uv_columns[c], _uv_columns[c + 1], p.x)
	var y := inverse_lerp(source_y[r], source_y[r + 1], p.y)
	var a := c * source_y.size() + r
	var b := a + source_y.size()
	# Match the diagonal shared by the rendered triangles.
	if x >= y:
		return _vertices[a] + x * (_vertices[b] - _vertices[a]) + y * (_vertices[b + 1] - _vertices[b])
	return _vertices[a] + y * (_vertices[a + 1] - _vertices[a]) + x * (_vertices[b + 1] - _vertices[a + 1])

static func _mirrored(width: float, a: float, b: float, c: float) -> PackedFloat32Array:
	return PackedFloat32Array([0, a, b, c, width - c, width - b, width - a, width])

static func _map(value: float, src: PackedFloat32Array, dst: PackedFloat32Array) -> float:
	for i in src.size() - 1:
		if value <= src[i + 1] and src[i + 1] > src[i]:
			return remap(value, src[i], src[i + 1], dst[i], dst[i + 1])
	return dst[-1]

func draw(canvas: CanvasItem) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, _vertices, PackedColorArray(), _uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
