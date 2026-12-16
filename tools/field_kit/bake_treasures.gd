extends SceneTree

const Bake := preload("res://tools/field_kit/bake_food.gd")
const SHEETS := {
	"bullion": ["silver_nugget","gold_nugget","gold_bar","golden_cicada","jade_cicada","bronze_mirror"],
	"jewels": ["amethyst_geode","emerald","blood_ruby","insect_amber","pearl_pendant","star_astrolabe"],
	"antiquities": ["stone_figurine","clay_figure","marble_head","silver_mask","jeweled_crown","imperial_seal"],
}
const SCALE := {
	"gold_nugget":0.72, "silver_nugget":0.69, "gold_bar":0.78,
	"emerald":0.70, "blood_ruby":0.75, "insect_amber":0.73, "pearl_pendant":0.74,
	"silver_mask":0.79, "stone_figurine":0.76, "jeweled_crown":0.88,
}

func _init() -> void:
	var brush := Image.load_from_file("res://tools/field_kit/masters/brush.png")
	if brush == null:
		quit(1)
		return
	var count := 0
	for key in SHEETS:
		var sheet := Image.load_from_file("res://tools/field_kit/masters/"+key+".png")
		if sheet == null or sheet.get_size() != Vector2i(1536,1024):
			push_error(key)
			quit(1)
			return
		sheet.convert(Image.FORMAT_RGBA8)
		for i in SHEETS[key].size():
			var id: String = SHEETS[key][i]
			var def := load("res://data/items/"+id+".tres") as ItemDef
			var raw := Bake.cut(sheet,key,i)
			if id in ["marble_head","blood_ruby"]:
				var master := "ruby_sweep" if id == "blood_ruby" else id
				var head := Image.load_from_file("res://tools/field_kit/masters/"+master+".png")
				if head == null:
					quit(1)
					return
				head.convert(Image.FORMAT_RGBA8)
				raw = head.get_region(Bake.Art.opaque_bounds(head))
				raw.fix_alpha_edges()
			if raw == null or def == null or def.id != StringName(id) or not def.tags.has(&"valuable"):
				push_error(id)
				quit(1)
				return
			print(id," ",raw.get_size()," tier=",def.rarity)
			Bake._paint(raw,brush,id)
			for px in [60,160]:
				var dims: Vector2i = def.shape.size_rotated(0)*px
				var img := Bake._fit(raw,dims,px,SCALE.get(id,0.83),id)
				var path := "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
				if not FileAccess.file_exists(path) or img.save_png(path) != OK:
					push_error(path)
					quit(1)
					return
				count += 1
	print("TREASURE_BAKE_OK ",count)
	quit()
