extends SceneTree

const Art := preload("res://tools/field_kit/art.gd")
const PREVIOUS := {
	"roasts_painterly": ["roast_meat_0","roast_meat_1","roast_meat_2","roast_meat_3","roast_meat_4"],
	"roasts": ["","","","","","salted_meat"],
	"snacks": ["candied_fruit","dried_fruit","ration","mead","strong_spirits","vegetable_soup"],
	"meals": ["field_rations","fruit_wine","smoked_fish","meat_stew","sealed_wine_jar","ale"],
}
const SHEETS := {
	"cuts": PREVIOUS["roasts_painterly"],
	"camp": ["ration","dried_fruit","candied_fruit","salted_meat","vegetable_soup","ale","mead","strong_spirits"],
	"larder": ["field_rations","fruit_wine","smoked_fish","meat_stew","sealed_wine_jar"],
}
const SCALE := {"roast_meat_0":0.72,"roast_meat_1":0.77,"roast_meat_2":0.79,
	"roast_meat_4":0.86,"dried_fruit":0.71,"ration":0.74,"salted_meat":0.78,"sealed_wine_jar":0.90}

static func cut(sheet: Image, key: String, i: int) -> Image:
	var cols := 4 if key == "camp" else 3
	var width := 1536/cols
	var region := Rect2i(i%cols*width,i/cols*512,width,512)
	if key == "meals" and i in [3,4]:
		region = Rect2i(0,512,531,512) if i == 3 else Rect2i(531,512,493,512)
	var tile := sheet.get_region(region)
	var bounds := Art.opaque_bounds(tile)
	if not bounds.has_area():
		return null
	var raw := tile.get_region(bounds)
	raw.fix_alpha_edges()
	return raw

func _init() -> void:
	for key in SHEETS:
		var sheet := Image.load_from_file("res://tools/field_kit/masters/"+key+".png")
		if sheet == null or sheet.get_size() != Vector2i(1536,1024):
			push_error(key)
			quit(1)
			return
		sheet.convert(Image.FORMAT_RGBA8)
		for i in SHEETS[key].size():
			var id: String = SHEETS[key][i]
			if id.is_empty() or ("--roasts-only" in OS.get_cmdline_user_args() and key != "cuts"):
				continue
			var def := load("res://data/items/"+id+".tres") as ItemDef
			var raw := cut(sheet,key,i)
			if raw == null or def == null or def.id != StringName(id):
				quit(1)
				return
			print(id," ",raw.get_size())
			for px in [60,160]:
				var size_px: Vector2i = def.shape.size_rotated(0)*px
				var img := _fit(raw,size_px,px,SCALE.get(id,0.83))
				var path := "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
				if not FileAccess.file_exists(path) or img.save_png(path) != OK:
					push_error(path)
					quit(1)
					return
	print("FOOD_BAKE_OK ",10 if "--roasts-only" in OS.get_cmdline_user_args() else 36)
	quit()

# These production PNGs are drawn directly. Include the approved soft contact shadow.
static func _fit(raw: Image, size_px: Vector2i, px: int, fill: float) -> Image:
	var pic := raw.duplicate() as Image
	var factor := Vector2(size_px)/Vector2(pic.get_size())
	var dims := (Vector2(pic.get_size())*minf(factor.x,factor.y)*fill).round()
	pic.resize(int(dims.x),int(dims.y),Image.INTERPOLATE_LANCZOS)
	var pos := (size_px-pic.get_size())/2
	var out := Image.create_empty(size_px.x,size_px.y,false,Image.FORMAT_RGBA8)
	var region := Rect2i(Vector2i.ZERO,pic.get_size())
	var shadow := pic.duplicate() as Image
	for y in shadow.get_height():
		for x in shadow.get_width():
			shadow.set_pixel(x,y,Color(0.13,0.07,0.03,pic.get_pixel(x,y).a*0.016))
	for dy in [-1,0,0,1]:
		for dx in [-1,0,0,1]:
			var offset := (Vector2(1,1.8)+Vector2(dx,dy)*1.25)*px/60.0
			out.blend_rect(shadow,region,pos+Vector2i(offset.round()))
	out.blend_rect(pic,region,pos)
	return out
