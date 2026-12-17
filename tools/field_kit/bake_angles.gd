extends SceneTree
const Art := preload("res://tools/field_kit/art.gd")

# Source order: two rows per group of four. Keep the wide scroll separate.
const ROOT := "res://tools/field_kit/"
const NAMES := ["apple","cheese","ale","poison_vial","gilded_ring","book","ration","silk_scroll"]
const FILL := [0.79,0.79,0.87,0.81,0.58,0.88,0.87,0.93]

func _init() -> void:
	var icons := Image.load_from_file(ROOT + "masters/angles.png")
	var rolls := Image.load_from_file(ROOT + "masters/scroll_pair.png")
	if icons == null or rolls == null:
		quit(1)
		return
	var dir := ROOT + "angles/"
	DirAccess.make_dir_recursive_absolute(dir)
	for side in 2:
		for i in NAMES.size():
			@warning_ignore("integer_division")
			var tile := icons.get_size() / 4
			@warning_ignore("integer_division")
			var src := icons.get_region(Rect2i(Vector2i(i % 4, (i / 4) * 2 + side) * tile, tile))
			if i == 7:
				@warning_ignore("integer_division")
				var half := rolls.get_height() / 2
				src = rolls.get_region(Rect2i(0, half * side, rolls.get_width(), half))
			src.convert(Image.FORMAT_RGBA8)
			var bounds := Art.opaque_bounds(src)
			if not bounds.has_area():
				push_error("Missing " + NAMES[i])
				quit(1)
				return
			var pic := src.get_region(bounds)
			pic.fix_alpha_edges()
			var shape := Vector2i.ONE
			if i == 5:
				shape = Vector2i(2,2)
			elif i == 7:
				shape = Vector2i(4,1)
			var extent := shape * 160
			var ratio := minf(float(extent.x)/bounds.size.x, float(extent.y)/bounds.size.y) * float(FILL[i])
			pic.resize(roundi(bounds.size.x*ratio), roundi(bounds.size.y*ratio), Image.INTERPOLATE_LANCZOS)
			var result := Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGBA8)
			@warning_ignore("integer_division")
			result.blit_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),(extent-pic.get_size())/2)
			var path: String = dir + ("a_" if side == 0 else "b_") + NAMES[i] + ".png"
			if result.save_png(path) != OK:
				push_error(path)
				quit(1)
				return
	print("ANGLE_SPRITES_OK 16")
	quit()
