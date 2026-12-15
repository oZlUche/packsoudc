extends RefCounted

# A private preview palette for the standalone scene. Both drag ghosts and
# InventoryView go through ItemPainter, so they share the very same textures.
const ITEMS := [
	"ration", "wild_berry", "poison_vial", "amethyst_geode",
	"brass_compass", "gilded_ring", "dried_herbs", "honey_jar",
	"rope_coil", "poxiao_token", "ale", "dried_fruit",
	"silk_scroll", "smoked_fish", "fruit_wine", "wooden_idol"
]
const CLOTH := {
	"war_pack": ["b4b28b", "635331"], "bag_leather": ["e5cc9d", "864827"],
	"bag_small": ["eddbb6", "925932"], "herb_pouch": ["b3c598", "475734"],
	"belt_potion": ["9eb8b3", "395454"], "sack": ["cfb58f", "745639"],
	"treasure_satchel": ["8092ac", "38435f"], "fanny_pack": ["dab891", "723e2c"],
	"studded_satchel": ["c58c77", "723c37"],
}
const DIR := "res://tools/field_kit/sprites/"
var saved := {}

# Preserve the original single-cell sprite in the historical angle/drag studies.
static func legacy_def(db: ItemDatabase, id: StringName) -> ItemDef:
	var def := db.get_def(id)
	if id == &"ale":
		def = def.duplicate() as ItemDef
		def.shape = ItemShape.new()
	return def

func install(db: ItemDatabase) -> void:
	for id in ITEMS:
		for prefix in ["","@2x/"]:
			var tex := load(DIR + prefix + id + ".png") as Texture2D
			var px := 60 if prefix == "" else 160
			if tex == null or Vector2i(tex.get_size()) != legacy_def(db,id).shape.size_rotated(0) * px:
				push_error("Sprite dimensions do not match shape: " + id)
				continue
			_register(prefix + id, tex)
	for id in CLOTH:
		var img := _linen(db.get_def(id).shape.size_rotated(0), CLOTH[id])
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		for prefix in ["","@2x/"]:
			_register(prefix + id, tex)

func _register(name: String, tex: Texture2D) -> void:
	var path := ItemPainter.ART_DIR + name + ".png"
	saved[path] = ItemPainter._art.get(path)
	ItemPainter._art[path] = tex

func restore() -> void:
	for path in saved:
		if saved[path] == null:
			ItemPainter._art.erase(path)
		else:
			ItemPainter._art[path] = saved[path]

# All stitches and folds are measured in cell coordinates so the border never
# stretches with bag dimensions. One pixel of the mask = 1/120 cell.
func _linen(cells: Vector2i, palette: Array, trim: int = 0) -> Image:
	var extent := cells * 120 + Vector2i.ONE * (2 * trim)
	var img := Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGBA8)
	var cloth := Color(palette[0])
	var edge := Color(palette[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 426
	for y in extent.y:
		for x in extent.x:
			var u := mini(x, extent.x - x - 1)
			var v := mini(y, extent.y - y - 1)
			var d := float(mini(u, v))
			if maxi(u,v) < 16:
				d = 16.0 - Vector2(u-16, v-16).length()
			if d < 1:
				continue
			var c := cloth
			if d < 3 or (d >= 9 and d < 11):
				c = edge.darkened(0.52)
			elif d < 9:
				c = edge.lightened(0.17 if d < 5 else 0.0)
				if d >= 6 and d < 8 and (x if v < u else y) % 10 < 6:
					c = Color("f5d399")
			elif d < 16:
				c = cloth.darkened(0.04 * (16 - d))
			elif ((x - trim) % 120 < 2 and y % 8 < 6) or ((y - trim) % 120 < 2 and x % 8 < 6):
				c = cloth.darkened(0.32)
			var weave := rng.randf_range(-0.032, 0.032) + (0.023 if (x+y) % 3 == 0 else -0.01)
			img.set_pixel(x, y, c * Color(1+weave, 1+weave, 1+weave))
	return img

# Ignore nearly transparent generation noise, then leave a soft two-pixel edge.
static func opaque_bounds(pic: Image) -> Rect2i:
	var lo := pic.get_size()
	var hi := Vector2i(-1,-1)
	for y in pic.get_height():
		for x in pic.get_width():
			if pic.get_pixel(x,y).a > 0.5:
				lo = lo.min(Vector2i(x,y))
				hi = hi.max(Vector2i(x,y))
	if hi.x < 0:
		return Rect2i()
	return Rect2i(lo,hi-lo+Vector2i.ONE).grow(2).intersection(Rect2i(Vector2i.ZERO,pic.get_size()))

static func draw_sprite(canvas: CanvasItem, tex: Texture2D, rect: Rect2, scale_px: float, shadow: bool) -> void:
	if shadow:
		# Weighted 3x3 silhouette, constant screen lighting on all materials.
		for y in [-1,0,1]:
			for x in [-1,0,1]:
				var weight := (2 if x == 0 else 1) * (2 if y == 0 else 1)
				var copy := rect
				copy.position += (Vector2(1.0,1.8) + Vector2(x,y)*1.25)*scale_px
				canvas.draw_texture_rect(tex,copy,false,Color(0.13,0.07,0.03,0.016*weight))
	canvas.draw_texture_rect(tex,rect,false)
