extends SceneTree

const Art := preload("res://tools/field_kit/art.gd")
const PREVIOUS := {
	"roasts_painterly": ["roast_meat_0","roast_meat_1","roast_meat_2","roast_meat_3","roast_meat_4"],
	"roasts": ["","","","","","salted_meat"],
	"snacks": ["candied_fruit","dried_fruit","ration","mead","strong_spirits","vegetable_soup"],
	"meals": ["field_rations","fruit_wine","smoked_fish","meat_stew","sealed_wine_jar","ale"],
}
const BRUSH_AMOUNT := 0.12
const SHEETS := {
	"tonics": ["salve","strong_salve","poison_vial","healing_draught","panacea","styptic_dressing"],
	"remedies": ["bandage","bandage_roll","bitter_root","antidote_kit","antidote_satchel"],
	"cuts": PREVIOUS["roasts_painterly"],
	"camp": ["ration","dried_fruit","candied_fruit","salted_meat","vegetable_soup","ale","mead","strong_spirits"],
	"larder": ["field_rations","fruit_wine","smoked_fish","meat_stew","sealed_wine_jar"],
}
# Select replacements by ID without changing the order used by the preview.
const ORTHO := {
	"elevations": ["salve","strong_salve","sealed_wine_jar","","styptic_dressing","candied_fruit"],
	"plan_finish": ["roast_meat_0","roast_meat_1","","ration","","bandage_roll"],
	"plan_meat": ["","","roast_meat_2"],
	"focus": ["bandage","roast_meat_3","roast_meat_4","mead"],
	"plan_kit": ["","","bitter_root","dried_fruit","salted_meat"],
}
# Optical adjustment in 60 px cell units. Never bake border padding into sprites.
const OPTICAL := {"roast_meat_0":Vector2(0.5,-1)}
const SCALE := {"bandage":0.71,"bandage_roll":0.77,"salve":0.75,"poison_vial":0.74,"bitter_root":0.86,
	"roast_meat_0":0.72,"roast_meat_1":0.77,"roast_meat_2":0.79,
	"roast_meat_4":0.86,"dried_fruit":0.71,"ration":0.74,"salted_meat":0.78,"sealed_wine_jar":0.90}

static func cut(sheet: Image, key: String, i: int) -> Image:
	var cols := 4 if key == "camp" else 3
	var width := floori(1536.0 / cols)
	var region := Rect2i(i%cols*width,floori(float(i) / cols)*512,width,512)
	if key == "tonics":
		# Tall stoppers reach above the half-way line.
		region = Rect2i(i%3*512,0 if i<3 else 438,512,438 if i<3 else 586)
	if key == "meals" and i in [3,4]:
		region = Rect2i(0,512,531,512) if i == 3 else Rect2i(531,512,493,512)
	var tile := sheet.get_region(region)
	var bounds := Art.opaque_bounds(tile)
	if not bounds.has_area():
		return null
	var raw := tile.get_region(bounds)
	raw.fix_alpha_edges()
	return raw

static func current_cut(sheet: Image, key: String, i: int, cache: Dictionary) -> Image:
	var id: String = SHEETS[key][i]
	for name in ORTHO:
		var tile: int = ORTHO[name].find(id)
		if tile < 0:
			continue
		if not cache.has(name):
			var src := Image.load_from_file("res://tools/field_kit/masters/"+name+".png")
			if src == null or src.get_size() != Vector2i(1536,1024):
				return null
			src.convert(Image.FORMAT_RGBA8)
			cache[name] = src
		return cut(cache[name],name,tile)
	return cut(sheet,key,i)

func _init() -> void:
	var cache := {}
	var brush := Image.load_from_file("res://tools/field_kit/masters/brush.png")
	if brush == null or brush.get_width() < 512 or brush.get_height() < 512:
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
			if id.is_empty() or ("--roasts-only" in OS.get_cmdline_user_args() and key != "cuts"):
				continue
			var def := load("res://data/items/"+id+".tres") as ItemDef
			var raw := current_cut(sheet,key,i,cache)
			if raw == null or def == null or def.id != StringName(id):
				quit(1)
				return
			print(id," ",raw.get_size())
			_paint(raw,brush,id)
			for px in [60,160]:
				var size_px: Vector2i = def.shape.size_rotated(0)*px
				var img := _fit(raw,size_px,px,SCALE.get(id,0.83),id)
				var path := "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
				count += 1
				if not FileAccess.file_exists(path) or img.save_png(path) != OK:
					push_error(path)
					quit(1)
					return
	print("FOOD_BAKE_OK ",count)
	quit()

# Mix only the value of the dry brush strokes, preserving hue and opacity.
static func _paint(raw: Image, brush: Image, id: String) -> void:
	var start := Vector2i(id.hash() % (brush.get_width()-512), floori(id.hash() / 37.0) % (brush.get_height()-512))
	var grain := brush.get_region(Rect2i(start,Vector2i(512,512)))
	grain.resize(raw.get_width(),raw.get_height(),Image.INTERPOLATE_BILINEAR)
	for y in raw.get_height():
		for x in raw.get_width():
			var c := raw.get_pixel(x,y)
			var stroke := clampf((grain.get_pixel(x,y).r-0.50)*6.0,-1.0,1.0)
			var gain := 1.0+BRUSH_AMOUNT*stroke
			raw.set_pixel(x,y,Color(c.r*gain,c.g*gain,c.b*gain,c.a))

# These production PNGs are drawn directly. Include the approved soft contact shadow.
static func _fit(raw: Image, size_px: Vector2i, px: int, fill: float, id: String = "") -> Image:
	var pic := raw.duplicate() as Image
	if METALS.has(id):
		_finish_metal(pic,id)
	var factor := Vector2(size_px)/Vector2(pic.get_size())
	var dims := (Vector2(pic.get_size())*minf(factor.x,factor.y)*fill).round()
	pic.resize(int(dims.x),int(dims.y),Image.INTERPOLATE_LANCZOS)
	if id in ["silver_goblet","gold_torque","gilded_phiale","glazed_inkstone"]:
		# The tight crop leaves less than a pixel outside the contour.
		var padded := Image.create_empty(pic.get_width()+4,pic.get_height()+4,false,Image.FORMAT_RGBA8)
		padded.blit_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),Vector2i(2,2))
		pic = padded
		_ink_edge(pic,0.18*px/60.0)
	var pos := Vector2i(Vector2(size_px-pic.get_size()) / 2.0)
	if OPTICAL.has(id):
		var shift: Vector2 = OPTICAL[id]
		pos += Vector2i((shift*px/60.0).round())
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

# Add a fraction of a pixel along the silhouette, leaving engraved lines intact.
static func _ink_edge(pic: Image, amount: float) -> void:
	var mask := pic.duplicate() as Image
	var ink := Color("361f16")
	for y in range(1,pic.get_height()-1):
		for x in range(1,pic.get_width()-1):
			var c := mask.get_pixel(x,y)
			if c.a >= 1.0:
				continue
			var across := maxf(mask.get_pixel(x-1,y).a,mask.get_pixel(x+1,y).a)
			var down := maxf(mask.get_pixel(x,y-1).a,mask.get_pixel(x,y+1).a)
			var added := (maxf(across,down)-c.a)*amount
			if added > 0.0:
				ink.a = added/(1.0-c.a)
				pic.set_pixel(x,y,ink.blend(c))

# The masks below refer to the opaque crop, before fitting or adding shadows.
const METALS := {
	"brass_compass":"gold", "silver_brooch":"silver",
	"silver_bar":"silver", "silver_ingot_large":"silver", "silver_goblet":"silver",
	"silver_platter":"silver", "gilded_relief":"gold",
	"golden_horn":"gold", "imperial_scepter":"gold", "silver_cane":"silver",
	"gold_ingot":"gold", "gold_torque":"gold", "gilded_phiale":"gold",
	"bronze_official_seal":"bronze", "gilded_ring":"gold",
	"golden_laurel":"gold", "golden_peacock":"gold", "golden_colossus":"gold",
	"golden_chariot":"gold", "bronze_ritual_vessel":"bronze", "gilded_bust":"gold",
	"gold_nugget":"gold", "gold_bar":"gold", "golden_cicada":"gold",
	"imperial_seal":"gold", "jeweled_crown":"gold", "star_astrolabe":"gold",
	"bronze_mirror":"bronze", "silver_mask":"silver", "silver_nugget":"silver",
	"pearl_pendant":"gold", "panacea":"gold", "healing_draught":"gold",
	"strong_salve":"gold", "ale":"gold", "mead":"gold",
}

static func _metal_pixel(id: String, kind: String, c: Color, uv: Vector2) -> bool:
	if c.a < 0.6 or c.r < 0.34:
		return false
	if kind == "silver":
		if id == "silver_cane" and uv.y > 0.19 and uv.y < 0.92:
			return false
		# Keep the brooch's blue cabochon out of the silver highlight pass.
		if id == "silver_brooch" and c.b > c.r*1.25:
			return false
		return c.b > c.r*0.55
	if c.r < c.g*1.07 or c.g < c.r*0.48 or c.b > c.g*0.72:
		return false
	match id:
		"brass_compass": return ((uv-Vector2(0.5,0.565))*Vector2(1.0,1.26)).length() > 0.41
		"pearl_pendant": return uv.y < 0.41
		"ale": return uv.y > 0.55 and uv.y < 0.76 and uv.x < 0.66 and c.r > 0.70
		"mead": return uv.y < 0.13 or uv.y > 0.79
		"healing_draught": return uv.y > 0.25 and uv.y < 0.34
		"strong_salve": return uv.y < 0.15 or uv.y > 0.74
	return true

static func _finish_metal(pic: Image, id: String) -> void:
	var kind: String = METALS[id]
	var silver := kind == "silver"
	var light := Color("dee3e6") if silver else Color("ffdf80")
	var shade := Color("3c4656") if silver else Color("803919")
	var dims := Vector2(pic.get_size())
	var step_px := maxi(1,roundi(minf(dims.x,dims.y)*0.021))
	var phase := float(id.hash()%9)*0.04
	# Read the upper bevel from the original values. Keep dark outlines intact.
	var src := pic.duplicate() as Image
	for y in pic.get_height():
		for x in pic.get_width():
			var c := src.get_pixel(x,y)
			var uv := Vector2(x,y)/dims
			if not _metal_pixel(id,kind,c,uv):
				continue
			var edge := src.get_pixel(maxi(0,x-step_px),maxi(0,y-step_px))
			var bevel := smoothstep(0.10,0.42,c.g-edge.g)
			var u := uv.x+uv.y*0.24+phase
			if id in ["star_astrolabe","bronze_mirror"]:
				u = atan2(uv.y-0.5,uv.x-0.5)/PI+phase
			var band := absf(fposmod(u,0.68)-0.37)
			var ridge := 1.0-smoothstep(0.018,0.08,band)
			var dark := 1.0-smoothstep(0.01,0.20,absf(band-0.15))
			var intensity := 0.68 if kind == "bronze" else 1.0
			var color := c.lerp(shade,dark*0.24*intensity)
			color = color.lerp(light,(ridge*0.44+bevel*0.36)*intensity)
			color.a = c.a
			pic.set_pixel(x,y,color)
