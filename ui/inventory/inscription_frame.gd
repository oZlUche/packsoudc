## Transparent frame artwork. All measurements use half-resolution source pixels.
extends RefCounted

const RIBBON := preload("res://assets/ui/tip/inscriptions/ribbon.png")

const ART := [
	preload("res://assets/ui/tip/inscriptions/clay.png"),
	preload("res://assets/ui/tip/inscriptions/hide.png"),
	preload("res://assets/ui/tip/inscriptions/mosaic.png"),
	preload("res://assets/ui/tip/inscriptions/marble.png"),
	preload("res://assets/ui/tip/inscriptions/laurel.png"),
	RIBBON,
]
# Left corner end, rail end, shoulder end and header height.
const CUTS := [
	Vector4(11, 86, 114, 42), Vector4(14, 66, 125, 44),
	Vector4(22, 40, 99, 37), Vector4(17, 78, 119, 38),
	Vector4(20, 48, 131, 47), Vector4(20, 94, 125, 37),
]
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
	var header := maxf(cuts.w, title_bottom)
	var scale := minf(header / cuts.w, (size.x - 12) / (2 * (cuts.x + cuts.z - cuts.y)))
	var seat: Vector2 = FLAG_SEATS[tier] * scale
	flag_seat = Vector2(size.x - seat.x, seat.y)
	var corner := cuts.x * scale
	var shoulder := (cuts.z - cuts.y) * scale
	var face := clampf(title_width / 2 + 5, 6, size.x / 2 - corner - shoulder)
	var join := size.x / 2 - face - shoulder
	source_x = _mirrored(extent.x, cuts.x, cuts.y, cuts.z)
	target_x = _mirrored(size.x, corner, join, join + shoulder)
	source_y = PackedFloat32Array([0, cuts.w, cuts.w + 30, extent.y])
	target_y = PackedFloat32Array([0, cuts.w * scale, size.y - (extent.y - cuts.w - 30), size.y])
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
	outline.clear()
	for point: Vector2 in silhouettes[tier]:
		outline.append(Vector2(_map(point.x / 2, source_x, target_x), _map(point.y / 2, source_y, target_y)))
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
	for y in 3:
		for x in 7:
			var src := Rect2(source_x[x], source_y[y], source_x[x + 1] - source_x[x], source_y[y + 1] - source_y[y])
			var dst := Rect2(target_x[x], target_y[y], target_x[x + 1] - target_x[x], target_y[y + 1] - target_y[y])
			if not src.has_area() or not dst.has_area():
				continue
			# Preserve the repeat pitch on the long runs of the border.
			var repeat_x := x == 1 or x == 5 or y == 2
			# The woven header is a continuous illustration. Its ends are at
			# different crossings, so repeating a slice breaks both strands.
			if y == 0 and texture == RIBBON:
				repeat_x = false
			var nx := maxi(1, roundi(dst.size.x / src.size.x)) if repeat_x else 1
			var ny := maxi(1, roundi(dst.size.y / src.size.y)) if y == 1 else 1
			var tile := dst.size / Vector2(nx, ny)
			for j in ny:
				for i in nx:
					canvas.draw_texture_rect_region(texture, Rect2(dst.position + Vector2(i,j) * tile, tile), Rect2(src.position * 2, src.size * 2))
