## 旧物桌和背包共用整件图。按原位取格，拼好后纹样和轮廓都能接上。
class_name RelicArt
extends RefCounted

const ART := {
	Relics.PLATE: preload("res://assets/items/relics/relic_plate.png"),
	Relics.MAP: preload("res://assets/items/relics/relic_map.png"),
	Relics.CLOCK: preload("res://assets/items/relics/relic_clock.png"),
	Relics.MIRROR: preload("res://assets/items/relics/relic_mirror.png"),
}

static var _cache: Dictionary = {}


static func of(id: StringName) -> Texture2D:
	if not _cache.has(id):
		var p := Relics.piece_of(id)
		var cells := Relics.home_cells(p["relic"], p["i"])
		var origin := ItemShape.min_of(cells)
		var box := Vector2i.ZERO
		for c in cells:
			box = box.max(c - origin + Vector2i.ONE)
		var src := whole(p["relic"]).get_image()
		if src.is_compressed():
			src.decompress()
		@warning_ignore("integer_division")     # 整图就是按格数画的
		var cell := src.get_size() / Relics.SIDE
		var img := Image.create_empty(box.x * cell.x, box.y * cell.y, false, src.get_format())
		for c in cells:
			img.blit_rect(src, Rect2i(c * cell, cell), (c - origin) * cell)
		_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


static func whole(relic: StringName) -> Texture2D:
	return ART[relic]
