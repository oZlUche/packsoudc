extends SceneTree

const Art := preload("res://tools/field_kit/art.gd")
const ROOT := "res://tools/field_kit/"
# Explicit bounds keep the tips of the sun crown above the atlas midpoint.
const REGIONS := [
	Rect2i(99,93,371,375), Rect2i(566,78,402,398), Rect2i(1066,53,372,414),
	Rect2i(80,537,396,454), Rect2i(540,505,445,486), Rect2i(1044,474,423,520)
]

func _init() -> void:
	var sheet := Image.load_from_file(ROOT + "masters/rings.png")
	if sheet == null or sheet.get_size() != Vector2i(1536,1024):
		push_error("Check ring sheet and crop regions")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ROOT + "rings")
	sheet.convert(Image.FORMAT_RGBA8)
	for i in REGIONS.size():
		var pic := sheet.get_region(REGIONS[i])
		var bounds := Art.opaque_bounds(pic)
		if not bounds.has_area():
			quit(1)
			return
		pic = pic.get_region(bounds)
		pic.fix_alpha_edges()
		# Same optical scale across the sheet. Crown and leaves extend above the hoop.
		var size_px := (Vector2(bounds.size) * 0.26).round()
		pic.resize(int(size_px.x),int(size_px.y),Image.INTERPOLATE_LANCZOS)
		var sprite := Image.create_empty(160,160,false,Image.FORMAT_RGBA8)
		@warning_ignore("integer_division")
		sprite.blit_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),(sprite.get_size()-pic.get_size())/2)
		if sprite.save_png(ROOT+"rings/ring_%d.png" % i) != OK:
			quit(1)
			return
	print("RING_SPRITES_OK 6")
	quit()
