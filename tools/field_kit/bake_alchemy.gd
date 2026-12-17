extends SceneTree

const Art := preload("res://tools/field_kit/art.gd")
const ROOT := "res://tools/field_kit/"

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT+"alchemy")
	for kind in ["vial","cheese"]:
		var sheet := Image.load_from_file(ROOT+"masters/"+kind+"s.png")
		if sheet == null or sheet.get_size() != Vector2i(1536,1024):
			quit(1)
			return
		sheet.convert(Image.FORMAT_RGBA8)
		for i in 6:
			# The floating stopper extends into the row above.
			var split := 475 if kind == "vial" and i%3 == 2 else 512
			var rect := Rect2i(512*(i%3),0 if i<3 else split,512,split if i<3 else 1024-split)
			var pic := sheet.get_region(rect)
			var bounds := Art.opaque_bounds(pic)
			print(kind,i," ",bounds)
			if not bounds.has_area():
				quit(1)
				return
			pic = pic.get_region(bounds)
			pic.fix_alpha_edges()
			var extent := 125 if kind == "cheese" else mini(116+i*8,136)
			var dims := (Vector2(bounds.size)*extent/bounds.size[bounds.size.max_axis_index()]).round()
			pic.resize(int(dims.x),int(dims.y),Image.INTERPOLATE_LANCZOS)
			var sprite := Image.create_empty(160,160,false,Image.FORMAT_RGBA8)
			@warning_ignore("integer_division")
			sprite.blit_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),(sprite.get_size()-pic.get_size())/2)
			if sprite.save_png(ROOT+"alchemy/%s_%d.png" % [kind,i]) != OK:
				quit(1)
				return
	print("ALCHEMY_SPRITES_OK 12")
	quit()
