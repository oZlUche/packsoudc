extends SceneTree

# godot --headless -s tools/field_kit/bake.gd -- <square-sheet.png> <scroll.png>
# The first source is a 4x4 sheet. Dedicated scroll replaces the fourth-row thumbnail.
const Art := preload("res://tools/field_kit/art.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Expected paths to the 4x4 master sheet and the wide scroll")
		quit(1)
		return
	var sheet := Image.load_from_file(args[0])
	var scroll := Image.load_from_file(args[1])
	if sheet == null or scroll == null or sheet.get_size() != Vector2i(1254,1254):
		push_error("Check master image dimensions and paths")
		quit(1)
		return
	var db := ItemDatabase.new()
	db.load_dir()
	@warning_ignore("integer_division")
	var tile := sheet.get_size() / 4
	for idx in Art.ITEMS.size():
		var id: String = Art.ITEMS[idx]
		@warning_ignore("integer_division")
		var pic := sheet.get_region(Rect2i(Vector2i(idx % 4, idx / 4) * tile, tile))
		if id == "silk_scroll":
			pic = scroll
		if id == "smoked_fish":
			pic.rotate_90(CLOCKWISE)
		pic.convert(Image.FORMAT_RGBA8)
		var bounds := _opaque_bounds(pic)
		if not bounds.has_area():
			push_error("Empty sprite: " + id)
			quit(1)
			return
		var spans := db.get_def(id).shape.size_rotated(0)
		var fill: float = {"gilded_ring":0.55, "smoked_fish":0.83, "silk_scroll":0.94,
			"wild_berry":0.71, "dried_fruit":0.72, "poxiao_token":0.76}.get(id,0.84)
		for px in [60,160]:
			var extent: Vector2i = spans * px
			var factor := minf(float(extent.x)/bounds.size.x, float(extent.y)/bounds.size.y) * fill
			var obj := pic.get_region(bounds)
			obj.fix_alpha_edges()
			obj.resize(roundi(bounds.size.x*factor),roundi(bounds.size.y*factor),Image.INTERPOLATE_LANCZOS)
			var sprite := Image.create_empty(extent.x,extent.y,false,Image.FORMAT_RGBA8)
			@warning_ignore("integer_division")
			sprite.blit_rect(obj,Rect2i(Vector2i.ZERO,obj.get_size()),(extent-obj.get_size())/2)
			var folder := Art.DIR + ("@2x/" if px == 160 else "")
			DirAccess.make_dir_recursive_absolute(folder)
			if sprite.save_png(folder+id+".png") != OK:
				push_error("Cannot export " + id)
				quit(1)
				return
	print("Exported ", Art.ITEMS.size()*2, " sprites")
	quit()

# Ignore nearly transparent generation noise, then leave a soft two-pixel edge.
func _opaque_bounds(pic: Image) -> Rect2i:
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
