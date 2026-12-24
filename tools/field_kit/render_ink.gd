extends SceneTree

## Standalone offline render. Input and output must be separate, never shade
## the previous run's output a second time.
const ROOT := "res://tools/field_kit/"
const MASTER := ROOT + "masters/style/"
const DIRECT := ROOT + "masters/direct/"
const PAGE := 2048
var viewport: SubViewport
var shader_material: ShaderMaterial
var records: Array[Dictionary] = []
var count := 0

func _init() -> void:
	call_deferred("_render")

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var direct_only := args.size() == 3 and args[2] == "--direct"
	var outline_only := args.size() == 3 and args[2] == "--outline"
	if (args.size() != 2 and not direct_only and not outline_only) or args[0] == args[1] \
			or (not direct_only and DisplayServer.get_name() == "headless"):
		printerr("Use Compatibility with a display and pass source and target folders. Append --direct for headless master-only export or --outline to ink finished sprites once.")
		quit(1)
		return
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/manifest.json"))
	var keys: Array[String] = []
	for id in manifest.items:
		keys.append(id)
		for state in manifest.variants.get(id, []):
			keys.append(id+"@"+state)
	viewport = SubViewport.new()
	viewport.size = Vector2i(PAGE, PAGE)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	shader_material = ShaderMaterial.new()
	shader_material.shader = load(ROOT+("outline.gdshader" if outline_only else "inventory_ink.gdshader"))
	for cell in [60,160]:
		var folder := "" if cell == 60 else "@2x/"
		if DirAccess.make_dir_recursive_absolute(args[1].path_join(folder)) != OK:
			quit(1)
			return
		shader_material.set_shader_parameter("cell_px",float(cell))
		var pos := Vector2i.ZERO
		var row := 0
		for id in keys:
			var file := folder+id+".png"
			var direct := FileAccess.file_exists(DIRECT+id+".png")
			if direct_only and not direct:
				continue
			var img := Image.load_from_file(args[0].path_join(file))
			if not img:
				quit(1)
				return
			img.convert(Image.FORMAT_RGBA8)
			if direct and not outline_only:
				var painted := _redraw(img,id,cell,true)
				if painted.save_png(args[1].path_join(file)) != OK:
					quit(1)
					return
				count += 1
				continue
			if not outline_only and FileAccess.file_exists(MASTER+id+".png"):
				img = _redraw(img,id,cell)
			var size := img.get_size()
			if pos.x+size.x > PAGE:
				pos = Vector2i(0,pos.y+row)
				row = 0
			if pos.y+size.y > PAGE:
				if not await _flush():
					quit(1)
					return
				pos = Vector2i.ZERO
				row = 0
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.texture = ImageTexture.create_from_image(img)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
			sprite.position = pos
			sprite.material = shader_material
			viewport.add_child(sprite)
			records.append({"area":Rect2i(pos,size),"path":args[1].path_join(file),"input":img})
			pos.x += size.x
			row = maxi(row,size.y)
		if not await _flush():
			quit(1)
			return
	print("INK_RENDER_OK ",count)
	quit()

func _redraw(base: Image, id: String, cell: int, direct := false) -> Image:
	var raw := Image.load_from_file((DIRECT if direct else MASTER)+id+".png")
	raw.convert(Image.FORMAT_RGBA8)
	raw.fix_alpha_edges()
	var body := Rect2i()
	for y in base.get_height():
		for x in base.get_width():
			if base.get_pixel(x,y).a > 0.5:
				var p := Rect2i(x,y,1,1)
				body = body.merge(p) if body.has_area() else p
	if direct and id in ["execution_blade","flame_execution_blade"]:
		# Leave breathing room for the brass pommel next to the empty cell.
		body.position.x -= ceili(cell*0.045)
	# Register the join between head and handle at the mask boundary.
	# Pairs are source pixel row and destination grid row.
	var joins := {
		"bronze_censer": Vector2i(203,1),
		"golden_horse": Vector2i(257,1),
		"decapitator_blade": Vector2i(644,4),
		"execution_blade": Vector2i(644,4),
		"flame_execution_blade": Vector2i(644,4),
	}
	if direct and id in joins:
		var join: Vector2i = joins[id]
		var dest := join.y*cell-body.position.y
		var upper := raw.get_region(Rect2i(0,0,raw.get_width(),join.x))
		var lower := raw.get_region(Rect2i(0,join.x,raw.get_width(),raw.get_height()-join.x))
		upper.resize(body.size.x,dest,Image.INTERPOLATE_LANCZOS)
		lower.resize(body.size.x,body.size.y-dest,Image.INTERPOLATE_LANCZOS)
		raw = Image.create_empty(body.size.x,body.size.y,false,Image.FORMAT_RGBA8)
		raw.blit_rect(upper,Rect2i(Vector2i.ZERO,upper.get_size()),Vector2i.ZERO)
		raw.blit_rect(lower,Rect2i(Vector2i.ZERO,lower.get_size()),Vector2i(0,dest))
	else:
		raw.resize(body.size.x,body.size.y,Image.INTERPOLATE_LANCZOS)
	var output := Image.create_empty(base.get_width(),base.get_height(),false,Image.FORMAT_RGBA8)
	var shadow := raw.duplicate() as Image
	for y in shadow.get_height():
		for x in shadow.get_width():
			shadow.set_pixel(x,y,Color(0.13,0.07,0.03,shadow.get_pixel(x,y).a*0.16))
	var rect := Rect2i(Vector2i.ZERO,body.size)
	output.blend_rect(shadow,rect,body.position+Vector2i((Vector2(1,1.8)*cell/60.0).round()))
	output.blend_rect(raw,rect,body.position)
	return output

func _flush() -> bool:
	if records.is_empty():
		return true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var page := viewport.get_texture().get_image()
	page.convert(Image.FORMAT_RGBA8)
	for r in records:
		var result := page.get_region(r.area)
		var src: Image = r.input
		# Preserve even faint contact shadows and the original antialiasing.
		var alpha := src.duplicate() as Image
		alpha.convert(Image.FORMAT_LA8)
		var data := result.get_data()
		var channel := alpha.get_data()
		for i in range(3,data.size(),4):
			data[i] = channel[i >> 1]
		result.set_data(src.get_width(),src.get_height(),false,Image.FORMAT_RGBA8,data)
		if result.save_png(r.path) != OK:
			return false
		count += 1
	for sprite in viewport.get_children():
		sprite.free()
	records.clear()
	return true
