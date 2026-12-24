extends SceneTree

# Input is independent transparent masters from the painting branch.
# A dry run validates and fits the entire set without replacing any art.
const Bake := preload("res://tools/field_kit/bake_food.gd")
const Batch := preload("res://tools/field_kit/night/batch.gd")
const ROOT := "res://tools/field_kit/masters/"
const WEAPON_REVIEW := ROOT+"weapon_review/"
const FILL := {
	"brass_compass":0.76, "silver_brooch":0.72, "warped_obsidian":0.74,
	"glazed_inkstone":0.76, "bronze_official_seal":0.74, "gilded_ring":0.71,
}

const METAL_FILL := {
	"silver_bar":0.77, "silver_ingot_large":0.84, "gold_ingot":0.84,
	"silver_goblet":0.84, "gold_torque":0.83, "gilded_phiale":0.84,
	"glazed_inkstone":FILL["glazed_inkstone"],
}
const SPANS := {
	"silver_bar":Vector2i(2,1), "silver_ingot_large":Vector2i(3,1), "gold_ingot":Vector2i(3,1),
	"silver_goblet":Vector2i(1,2), "gold_torque":Vector2i(2,1), "gilded_phiale":Vector2i(2,1),
}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var metals := "--metals" in args
	var fills := METAL_FILL if metals else FILL
	var source := ROOT if metals else ROOT.path_join("valuables_six")
	var reviewed := "--weapon-review" in args
	var weapons := "--weapons" in args
	var queued := "--batch" in args or reviewed or weapons
	var folders := {}
	if queued:
		var db := ItemDatabase.new()
		db.load_dir()
		var key := Batch.selected()
		var groups := Batch.plan(db)
		var group: Dictionary = groups.get(key,{})
		if reviewed or weapons:
			if "--batch" in args or "--source" in args or (reviewed and weapons):
				push_error("Use --weapons or --weapon-review on its own")
				quit(1)
				return
			for batch_key: String in groups:
				var batch: Dictionary = groups[batch_key]
				for item_id: String in batch:
					var item := db.get_def(item_id.get_slice("@",0))
					if not item.tags.has(&"weapon"):
						continue
					if reviewed and not FileAccess.file_exists(WEAPON_REVIEW+item_id+".png"):
						continue
					group[item_id] = batch[item_id]
					folders[item_id] = Batch.ROOT.path_join(batch_key)
		if group.is_empty() or metals:
			push_error("Expected --batch <existing three-digit batch> without --metals")
			quit(1)
			return
		fills = {}
		for id in group:
			fills[id] = group[id].fill
		source = Batch.ROOT.path_join(key)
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
	for id: String in fills:
		var base_id := id.get_slice("@",0)
		var def := load("res://data/items/"+base_id+".tres") as ItemDef
		var folder: String = folders.get(id,source)
		if metals:
			folder = source.path_join("valuables_six" if id == "glazed_inkstone" else "precious_metals")
		# Use the approved redraw on subsequent per-batch bakes as well.
		var refit := queued and not "--source" in args and FileAccess.file_exists(WEAPON_REVIEW+id+".png")
		if refit:
			folder = WEAPON_REVIEW
		var path := folder.path_join(id+".png")
		var span: Vector2i = def.shape.size_rotated(0) if queued and def else SPANS.get(id,Vector2i.ONE)
		if not def or def.id != StringName(base_id) or def.shape.size_rotated(0) != span or (not queued and not def.tags.has(&"valuable")):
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
		Bake._paint(icon,brush,base_id)
		if queued and def.tags.has(&"weapon"):
			_finish_weapon(icon,refit)
		for px: int in [60,160]:
			var canvas := Vector2i(ItemPainter.art_rect(def, px).size.round())
			var fitted := canvas if base_id in ["bone_great_club", "boneiron_club", "thunder_boneiron_club"] else span*px
			var result := Bake._fit(icon,fitted,px,fills[id],base_id)
			if refit:
				# Keep a continuous warm edge on the lighter bone and steel.
				Bake._ink_edge(result,minf(1.0,0.64*px/60.0))
			if base_id == "mithril_ingot":
				_soften_mithril_highlights(result)
			if not _validate_cells(result,def,span,px):
				quit(1)
				return
			if canvas != result.get_size():
				var strip := Image.load_from_file(ROOT+"quillons/"+base_id+".png")
				if not strip or strip.get_size() != Vector2i(336, 54):
					push_error("Missing guard strip "+base_id)
					quit(1)
					return
				result = _guard(result, strip, canvas, px)
			var box := Bake.Art.opaque_bounds(result)
			var offset := Vector2(box.position)+Vector2(box.size)*0.5-Vector2(canvas)*0.5
			# The curved femur has an optical shift to keep the grip inside its occupied column.
			var expected: Vector2 = Bake.OPTICAL.get(base_id, Vector2.ZERO) * (px / 60.0)
			if not box.has_area() or (offset-expected).length() > px*0.04:
				push_error("Check centering for "+id)
				quit(1)
				return
			var out := "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
			if not FileAccess.file_exists(out) and not (queued and id in ["lone_king_pack","ooze_sludge"]):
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
	var label := "METALS" if metals else "SIX"
	print("BATCH" if queued else label,"_BAKE_OK files=",pending.size()," write=","--write" in args)
	quit()

# Work on the painted master, never on a previous export or on its contact shadow.
# The newer set has pale steel. Reduce its broad reflections but retain bone and leather.
# On the older set, sample each silhouette separately so dark engravings and light
# ivory do not receive the same correction. Leave ink, cutouts and point glints intact.
# 定稿使用 quillons.gd 的第 4 档。只烘焙两翼，剑身保持逐像素对齐。
static func _guard(body: Image, strip: Image, canvas: Vector2i, px: int) -> Image:
	var out := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	strip.convert(Image.FORMAT_RGBA8)
	strip.fix_alpha_edges()
	# 条带中两端各 50 px 是菱形端头，金属杆的实色部分厚 23 px。
	var density := px * 4
	var width := roundi(1.35 * density)
	var cap := roundi(0.24 * density)
	var h := ceili(0.24 * density * 54.0 / 23.0)
	var wings := Image.create_empty(width, h, false, Image.FORMAT_RGBA8)
	for side in [0, 1]:
		var tip := strip.get_region(Rect2i(286 * side, 0, 50, 54))
		tip.resize(cap, roundi(0.17 * density * 54 / 23.0), Image.INTERPOLATE_LANCZOS)
		wings.blit_rect(tip, Rect2i(Vector2i.ZERO, tip.get_size()), Vector2i((width-cap)*side, roundi((h-tip.get_height())*0.5)))
		var run := roundi((1.35 * 0.5 - 0.24) * density) - cap
		for i in run:
			var t := float(i) / run
			var u := 50 + floori(t * 14)
			var col := strip.get_region(Rect2i(u if side == 0 else 335-u, 0, 1, 54))
			col.resize(1, roundi(lerpf(0.17, 0.24, t) * density * 54 / 23.0), Image.INTERPOLATE_BILINEAR)
			var x := cap+i if side == 0 else width-1-cap-i
			wings.blit_rect(col, Rect2i(Vector2i.ZERO, col.get_size()), Vector2i(x, roundi((h-col.get_height())*0.5)))
	wings.fix_alpha_edges()
	wings.resize(roundi(1.35 * px), roundi(h * 0.25), Image.INTERPOLATE_LANCZOS)
	out.blit_rect(wings, Rect2i(Vector2i.ZERO, wings.get_size()), Vector2i(roundi((canvas.x-wings.get_width())*0.5), roundi(2.47*px-wings.get_height()*0.5)))
	out.blend_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i(roundi((canvas.x-px)*0.5), 0))
	out.fix_alpha_edges()
	return out


## 秘银锭保留原稿。只压缩高亮区，四周倒角和星印仍按原来的明暗关系显示。
static func _soften_mithril_highlights(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var light := c.get_luminance()
			if c.a > 0.0 and light > 0.72:
				var scale := 1.0 - 0.32 * (light - 0.72) / light
				img.set_pixel(x, y, Color(c.r * scale, c.g * scale, c.b * scale, c.a))


static func _finish_weapon(icon: Image, refit: bool) -> void:
	var sum := 0.0
	var count := 0
	if not refit:
		for y in range(0,icon.get_height(),5):
			for x in range(0,icon.get_width(),5):
				var c := icon.get_pixel(x,y)
				if c.a >= 0.5:
					sum += c.get_luminance()
					count += 1
	var average := sum / maxf(count,1)
	var gain := clampf((0.52-average)*1.12,0.038,0.36)
	for y in icon.get_height():
		for x in icon.get_width():
			var c := icon.get_pixel(x,y)
			if c.a <= 0.0:
				continue
			var value := c.get_luminance()
			var glint := smoothstep(0.82,0.99,value)
			var steel := smoothstep(-0.09,0.015,c.b-c.r)*(1.0-smoothstep(0.25,0.55,c.s))
			if refit:
				var reflection := smoothstep(0.24,0.64,value)*(1.0-glint)
				var factor := 1.0-reflection*(0.035+0.125*steel)
				icon.set_pixel(x,y,Color(c.r*factor,c.g*factor,c.b*factor,c.a))
			else:
				var middle := smoothstep(0.055,0.245,value)*(1.0-smoothstep(0.44,0.85,value))
				var light := Color(1.0,0.93,0.82,c.a).lerp(Color(0.84,0.93,1.0,c.a),steel)
				# Saturated magic and blood-red inlays keep their local hue.
				var tint := Color.from_hsv(c.h,c.s*0.78,1.0,c.a)
				light = light.lerp(tint,0.72*smoothstep(0.18,0.58,c.s))
				icon.set_pixel(x,y,c.lerp(light,gain*middle))

# Reject overlaps before clearing soft shadow fringes in inventory gaps.
func _validate_cells(img: Image, def: ItemDef, span: Vector2i, px: int) -> bool:
	for y in span.y:
		for x in span.x:
			var cell := Vector2i(x,y)
			var rect := Rect2i(cell*px+Vector2i(Vector2(img.get_size()-span*px) / 2.0),Vector2i.ONE*px)
			var region := img.get_region(rect)
			if cell in def.shape.cells:
				if not Bake.Art.opaque_bounds(region).has_area():
					push_error("%s has no visible pixels at %s" % [def.id,cell])
					return false
				if def.shape.cells.size() < span.x*span.y:
					var visible := 0
					for row in px:
						for col in px:
							if region.get_pixel(col,row).a >= 0.5:
								visible += 1
					print("CELL_COVERAGE %s px=%d cell=%s %.1f%%" % [def.id,px,cell,100.0*visible/(px*px)])
				continue
			for v in px:
				for u in px:
					if region.get_pixel(u,v).a > 0.25:
						push_error("%s overlaps gap %s" % [def.id,cell])
						return false
			img.fill_rect(rect,Color.TRANSPARENT)
	return true
