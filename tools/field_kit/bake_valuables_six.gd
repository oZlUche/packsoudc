extends SceneTree

# Input is the six separate transparent masters from the painting branch.
# A dry run validates and fits the entire set without replacing any art.
const Bake := preload("res://tools/field_kit/bake_food.gd")
const ROOT := "res://tools/field_kit/masters/valuables_six/"
const FILL := {
	"brass_compass":0.76, "silver_brooch":0.72, "warped_obsidian":0.74,
	"glazed_inkstone":0.76, "bronze_official_seal":0.74, "gilded_ring":0.71,
}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var source := ROOT
	if "--source" in args:
		if args.find("--source")+1 >= args.size():
			quit(1)
			return
		source = args[args.find("--source")+1]
	var brush := Image.load_from_file("res://tools/field_kit/masters/brush.png")
	if not brush:
		quit(1)
		return
	var pending := {}
	for id: String in FILL:
		var def := load("res://data/items/"+id+".tres") as ItemDef
		var path := source.path_join(id+".png")
		if not def or def.id != StringName(id) or def.shape.size_rotated(0) != Vector2i.ONE or not def.tags.has(&"valuable"):
			push_error("Unexpected definition for "+id)
			quit(1)
			return
		if not FileAccess.file_exists(path):
			push_error("Missing master "+path)
			quit(1)
			return
		var raw := Image.load_from_file(path)
		if not raw or mini(raw.get_width(),raw.get_height()) < 512 or raw.detect_alpha() == Image.ALPHA_NONE:
			push_error("Need a transparent master of at least 512 px for "+id)
			quit(1)
			return
		raw.convert(Image.FORMAT_RGBA8)
		var bounds := Bake.Art.opaque_bounds(raw)
		if not bounds.has_area() or not Rect2i(Vector2i.ZERO,raw.get_size()).grow(-1).encloses(bounds):
			push_error("Empty or clipped master "+id)
			quit(1)
			return
		var icon := raw.get_region(bounds)
		icon.fix_alpha_edges()
		Bake._paint(icon,brush,id)
		for px: int in [60,160]:
			var result := Bake._fit(icon,Vector2i.ONE*px,px,FILL[id],id)
			var box := Bake.Art.opaque_bounds(result)
			var offset := Vector2(box.position)+Vector2(box.size)*0.5-Vector2.ONE*px*0.5
			if not box.has_area() or offset.length() > px*0.04:
				push_error("Check centering for "+id)
				quit(1)
				return
			var out := "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
			if not FileAccess.file_exists(out):
				push_error("Missing original "+out)
				quit(1)
				return
			print(id," px=",px," bounds=",box," offset=",offset)
			pending[out] = result
	if "--write" in args:
		for path in pending:
			if pending[path].save_png(path) != OK:
				push_error("Failed to save "+path)
				quit(1)
				return
	print("SIX_BAKE_OK files=",pending.size()," write=","--write" in args)
	quit()
