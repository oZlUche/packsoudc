## Run with godot --headless --script res://tools/bake_tooltip_frames.gd after editing a frame SVG.
extends SceneTree

const FRAME_DIR := "res://assets/ui/tip/"
const DESIGN_SIZE := 60
const SAMPLE_SCALE := 4

func _initialize() -> void:
	for material in ["iron", "leather", "tessera", "meander", "laurel", "solar"]:
		var path := FRAME_DIR + "frame_" + String(material)
		var image := Image.new()
		var result := image.load_svg_from_string(FileAccess.get_file_as_string(path + ".svg"), SAMPLE_SCALE)
		if result != OK or image.get_size() != Vector2i.ONE * DESIGN_SIZE * SAMPLE_SCALE:
			push_error("Cannot rasterize " + path)
			quit(1)
			return
		image.resize(DESIGN_SIZE, DESIGN_SIZE, Image.INTERPOLATE_LANCZOS)
		if image.save_png(path + ".png") != OK:
			push_error("Cannot save " + path)
			quit(1)
			return
	quit()
