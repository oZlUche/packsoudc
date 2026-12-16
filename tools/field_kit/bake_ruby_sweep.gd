extends SceneTree

const Bake := preload("res://tools/field_kit/bake_food.gd")
const ROOT := "res://tools/field_kit/"

func _init() -> void:
	var source := Image.load_from_file(ROOT+"masters/ruby_sweep.png")
	var brush := Image.load_from_file(ROOT+"masters/brush.png")
	if not source or not brush:
		quit(1)
		return
	source.convert(Image.FORMAT_RGBA8)
	var bounds := Bake.Art.opaque_bounds(source)
	var icon := source.get_region(bounds)
	icon.fix_alpha_edges()
	Bake._paint(icon,brush,"blood_ruby")
	for px in [60,160]:
		var img := Bake._fit(icon,Vector2i.ONE*px,px,0.75,"blood_ruby")
		var path := "res://assets/items/"+("@2x/" if px == 160 else "")+"blood_ruby.png"
		if img.save_png(ROOT+"ruby_sweep_%d.png" % px) != OK or img.save_png(path) != OK:
			quit(1)
			return
	print("SWEEP_BAKE_OK ",bounds)
	quit()
