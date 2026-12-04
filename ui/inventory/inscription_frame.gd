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
var flag_seat := Vector2.ZERO
static var silhouettes := {}
var texture: Texture2D
var source_x: PackedFloat32Array
var source_y: PackedFloat32Array
var target_x: PackedFloat32Array
var target_y: PackedFloat32Array
var outline := PackedVector2Array()

func layout(tier: int, size: Vector2, title_width: float, title_bottom: float) -> void:
	texture = ART[tier]
	var extent := texture.get_size() / 2.0
	var cuts: Vector4 = CUTS[tier]
	var header := maxf(MIN_HEADER_HEIGHT, title_bottom)
	# A wrapped title needs more height, but its shoulder pieces must still
	# leave room for the widest line and a visible rail on each side.
	var face := clampf(title_width / 2 + TITLE_PADDING, 6, size.x / 2 - 12)
	var scale := minf(MIN_HEADER_HEIGHT / cuts.w, (size.x / 2 - face - 2) / (cuts.x + cuts.z - cuts.y))
	var seat: Vector2 = FLAG_SEATS[tier]
	var corner := cuts.x * scale
	var shoulder := (cuts.z - cuts.y) * scale
	var join := size.x / 2 - face - shoulder
	source_x = _mirrored(extent.x, cuts.x, cuts.y, cuts.z)
	target_x = _mirrored(size.x, corner, join, join + shoulder)
	var clear: Vector2 = FACE_Y[tier]
	source_y = PackedFloat32Array([0, clear.x, clear.y, cuts.w, extent.y - FOOT_HEIGHT[tier], extent.y])
	target_y = PackedFloat32Array([0, RAIL_HEIGHT, header - RAIL_HEIGHT, header, size.y - FOOT_HEIGHT[tier], size.y])
	flag_seat = Vector2(size.x - seat.x * scale, _map(seat.y, source_y, target_y))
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
	# Hit testing and the pin outline use the same cuts as the drawing pass.
	var body_source := PackedFloat32Array([0, source_x[1], source_x[6], source_x[7]])
	var body_target := PackedFloat32Array([0, target_x[1], target_x[6], target_x[7]])
	outline.clear()
	for point: Vector2 in silhouettes[tier]:
		var pos := point / 2
		var x := _map(pos.x, source_x, target_x) if pos.y < source_y[HEADER_END] else _map(pos.x, body_source, body_target)
		outline.append(Vector2(x, _map(pos.y, source_y, target_y)))
	if not outline.is_empty():
		outline.append(outline[0])

static func _mirrored(width: float, a: float, b: float, c: float) -> PackedFloat32Array:
	return PackedFloat32Array([0, a, b, c, width - c, width - b, width - a, width])

static func _map(value: float, src: PackedFloat32Array, dst: PackedFloat32Array) -> float:
	for i in src.size() - 1:
		if value <= src[i + 1] and src[i + 1] > src[i]:
			return remap(value, src[i], src[i + 1], dst[i], dst[i + 1])
	return dst[-1]

func draw(canvas: CanvasItem) -> void:
	for y in source_y.size() - 1:
		# Only the header follows the name. The sides and foot share fixed
		# corners and a single uninterrupted field of artwork between them.
		var columns := [0, 1, 2, 3, 4, 5, 6, 7] if y < HEADER_END else [0, 1, 6, 7]
		for i in columns.size() - 1:
			var left: int = columns[i]
			var right: int = columns[i + 1]
			var src := Rect2(Vector2(source_x[left], source_y[y]) * 2, Vector2.ZERO)
			src.end = Vector2(source_x[right], source_y[y + 1]) * 2
			var dst := Rect2(Vector2(target_x[left], target_y[y]).round(), Vector2.ZERO)
			dst.end = Vector2(target_x[right], target_y[y + 1]).round()
			if src.has_area() and dst.has_area():
				canvas.draw_texture_rect_region(texture, dst, src)
