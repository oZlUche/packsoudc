## RELIC-01：旧物碎块的图。等美术之前先用线条画：每件一种底色，花纹是连着格子中心的粗线
class_name RelicArt
extends RefCounted

const CELL := 72
const HALF := 36
const LINE_HALF := 7
const EDGE := 3
const BASE := {Relics.PLATE: Color("d8cdb8"), Relics.MAP: Color("d9c08c"), Relics.CLOCK: Color("a79a86"), Relics.MIRROR: Color("a9bcc4")}
const INK := {Relics.PLATE: Color("3f5f8a"), Relics.MAP: Color("8a3f2e"), Relics.CLOCK: Color("4a3a20"), Relics.MIRROR: Color("4d5f6e")}

static var _cache: Dictionary = {}


## 一块碎块（没转时）的图
static func of(id: StringName) -> Texture2D:
	if not _cache.has(id):
		var p := Relics.piece_of(id)
		_cache[id] = _paint(p["relic"], Relics.laid(p["relic"], p["i"], Vector2i.ZERO, 0), true)
	return _cache[id]


## 拼好的整件
static func whole(relic: StringName) -> Texture2D:
	if not _cache.has(relic):
		var all := {}
		for i in Relics.LETTERS.length():
			all.merge(Relics.laid(relic, i, ItemShape.min_of(Relics.home_cells(relic, i)), 0))
		_cache[relic] = _paint(relic, all, false)
	return _cache[relic]


static func _paint(relic: StringName, cells: Dictionary, crack: bool) -> Texture2D:
	var box := Vector2i.ZERO
	for c: Vector2i in cells:
		box = box.max(c + Vector2i.ONE)
	var img := Image.create_empty(box.x * CELL, box.y * CELL, false, Image.FORMAT_RGBA8)
	var base: Color = BASE[relic]
	var ink: Color = INK[relic]
	for c: Vector2i in cells:
		var at := c * CELL
		img.fill_rect(Rect2i(at, Vector2i(CELL, CELL)), base)
		for d in 4:
			if not cells.has(c + Relics.DIRS[d]):
				img.fill_rect(_side(at, d), base.darkened(0.55) if crack else base.darkened(0.35))
		var mid := at + Vector2i(HALF, HALF)
		for d: int in cells[c]:
			var to := mid + Relics.DIRS[d] * HALF
			var lo := mid.min(to) - Vector2i.ONE * LINE_HALF
			var hi := mid.max(to) + Vector2i.ONE * LINE_HALF
			img.fill_rect(Rect2i(lo, hi - lo).intersection(Rect2i(at, Vector2i(CELL, CELL))), ink)
	return ImageTexture.create_from_image(img)


static func _side(at: Vector2i, d: int) -> Rect2i:
	match d:
		0: return Rect2i(at, Vector2i(CELL, EDGE))
		1: return Rect2i(at + Vector2i(CELL - EDGE, 0), Vector2i(EDGE, CELL))
		2: return Rect2i(at + Vector2i(0, CELL - EDGE), Vector2i(CELL, EDGE))
	return Rect2i(at, Vector2i(EDGE, CELL))
