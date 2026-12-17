## 单手剑护手等比例试排。仅在本工具里扩展画面或复制占格，正式道具不变。
extends SceneTree

const Export := preload("res://tools/field_kit/bake_valuables_six.gd")
const SIZE := Vector2i(1352, 864)
const IDS := [&"imperial_sword", &"mithril_sword"]
const WIDTHS := [0.0, 1.18, 1.5, 1.92, 2.24]
const TITLES := ["A   现版", "B   微越线", "C   短翼", "D   长翼", "E   十字占格"]
const NOTES := ["约 0.74 格", "每侧多 0.09 格", "每侧多 0.25 格", "每侧多 0.46 格", "每侧多 0.62 格"]
# 横杆在根部和端头接缝处的实色厚度，单位为格。第一档保留细杆供对照。
const PROFILES := [Vector2(0.068, 0.068), Vector2(0.14, 0.10), Vector2(0.19, 0.14), Vector2(0.24, 0.17), Vector2(0.29, 0.20)]
const SOURCE := "res://tools/field_kit/masters/quillons/%s.png"

class Sample extends InventoryView:
	var mode: int
	var profile: int
	var stock: Dictionary
	var bodies: Dictionary
	var tips: Dictionary
	var swords: Array[ItemInstance] = []

	func add_sword(id: StringName, origin: Vector2i, rot: int) -> void:
		var def: ItemDef = stock[id]
		if mode == 4:
			def = def.duplicate()
			def.shape = ItemShape.new()
			def.shape.cells = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(0, 2), Vector2i(2, 2)]
		var inst := ItemInstance.create(def)
		var placed := inventory.place(inst, origin, rot)
		assert(placed)
		swords.append(inst)
		veiled[inst.uid] = true
		for c in inst.cells():
			assert(inventory.cell_uid(origin + c) == inst.uid)

	func _draw() -> void:
		super._draw()
		if not inventory.requires_bag:
			for c in swords[0].cells():
				var p := cell_origin_px(swords[0].origin + c)
				draw_rect(Rect2(p, Vector2.ONE * cell_px), Color("e6c27b45"))
			for x in 4:
				draw_line(Vector2(x, 0)*cell_px, Vector2(x, 4)*cell_px, Color("f5d9a871"))
			for y in 5:
				draw_line(Vector2(0, y)*cell_px, Vector2(3, y)*cell_px, Color("f5d9a871"))
		for inst in swords:
			var id := inst.def.id
			var anchor := cell_origin_px(inst.origin)
			var xf := ItemPainter.art_transform(inst.def, inst.rotation, anchor, cell_px)
			if mode == 4:
				xf = xf.translated_local(Vector2(cell_px, 0))
			if mode > 0:
				draw_set_transform_matrix(xf)
				draw_wings(tips[id], WIDTHS[mode])
				draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_set_transform_matrix(xf)
			draw_texture_rect(bodies[id][160 if cell_px > 60 else 60], Rect2(Vector2.ZERO, Vector2(1, 4)*cell_px), false)
			draw_set_transform_matrix(Transform2D.IDENTITY)

	# 在端头与宝石间用梯形映射直杆，保留金属亮边和深色外沿。源图杆宽 23 像素。
	func draw_wings(tex: Texture2D, width: float) -> void:
		var ratio: Vector2 = PROFILES[profile]
		var y := 2.47 * cell_px
		var root_half := ratio.x * cell_px * 27.0 / 23.0
		var tip_half := ratio.y * cell_px * 27.0 / 23.0
		var cap_w := minf(1.95 * ratio.y, 0.24) * cell_px
		for side: int in [-1, 1]:
			var end := (0.5 + side * width * 0.5) * cell_px
			var start := (0.5 + side * 0.24) * cell_px
			var joint := end - side * cap_w
			var cap := Rect2(0 if side < 0 else 286, 0, 50, 54)
			var u := 50.0 if side < 0 else 286.0
			# 分段贴合，避免梯形内部的金属亮边在对角线处折弯。
			for j in 6:
				var a := j / 6.0
				var b := (j + 1) / 6.0
				var x0 := lerpf(joint, start, a)
				var x1 := lerpf(joint, start, b)
				var h0 := lerpf(tip_half, root_half, a)
				var h1 := lerpf(tip_half, root_half, b)
				var u0 := u - side * 14 * a
				var u1 := u - side * 14 * b
				var uv := PackedVector2Array()
				for p in [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 54), Vector2(u0, 54)]:
					uv.append(p / tex.get_size())
				var corners := PackedVector2Array([
					Vector2(x0, y-h0), Vector2(x1, y-h1),
					Vector2(x1, y+h1), Vector2(x0, y+h0)])
				draw_colored_polygon(corners, Color.WHITE, uv, tex)
			draw_texture_rect_region(tex, Rect2(minf(end, joint), y-tip_half, cap_w, 2*tip_half), cap)


func _initialize() -> void:
	call_deferred("capture")


func caption(panel: Control, s: String, x: int, y: int, w: int, px: int, color: String) -> void:
	var label := Label.new()
	label.text = s
	label.position = Vector2(x, y)
	label.size = Vector2(w, px+12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", Color(color))
	panel.add_child(label)


func capture() -> void:
	root.content_scale_size = SIZE
	root.size = SIZE
	var panel := ColorRect.new()
	panel.size = SIZE
	panel.color = Color("201d1c")
	root.add_child(panel)
	var db := ItemDatabase.new()
	db.load_dir()
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[-1].begins_with("--"):
		push_error("最后一个参数应为截图输出路径")
		quit(1)
		return
	var thickness := "--thickness" in args
	var selected := 4 if "--wide" in args else 2
	var reverse := "--reverse" in args
	var stock := {}
	var tips := {}
	var bodies := {}
	# 用未装护手的母稿重建旧版基准，避免把试排条带叠在定稿护手上。
	var brush := Image.load_from_file("res://tools/field_kit/masters/brush.png")
	for id in IDS:
		stock[id] = db.get_def(id)
		var raw := Image.load_from_file(Export.WEAPON_REVIEW + String(id) + ".png")
		raw.convert(Image.FORMAT_RGBA8)
		var icon := raw.get_region(Export.Bake.Art.opaque_bounds(raw))
		icon.fix_alpha_edges()
		Export.Bake._paint(icon, brush, id)
		Export._finish_weapon(icon, true)
		bodies[id] = {}
		for px in [60, 160]:
			var body := Export.Bake._fit(icon, Vector2i(1, 4)*px, px, 0.93, id)
			Export.Bake._ink_edge(body, minf(1.0, 0.64*px/60.0))
			bodies[id][px] = ImageTexture.create_from_image(body)
		var img := Image.load_from_file(SOURCE % id)
		assert(img != null and img.get_size() == Vector2i(336, 54))
		tips[id] = ImageTexture.create_from_image(img)
	for i in WIDTHS.size():
		var x := 28 + i * 264
		var mode: int = selected if thickness else i
		var profile: int = i if thickness else 3
		var title: String = TITLES[i]
		var note: String = NOTES[i] + ("  ·  占 6 格" if mode == 4 else "  ·  占 4 格")
		if thickness:
			title = ["1   细杆原稿", "2   略厚", "3   中等", "4   厚实", "5   加厚"][i]
			note = "根部 %.2f 格  ·  末段 %.2f 格" % [PROFILES[i].x, PROFILES[i].y]
		caption(panel, title, x, 10, 240, 23, "f4ddb5")
		caption(panel, note, x, 46, 240, 16, "ccb99c")
		for packed in [false, true]:
			var board := Sample.new()
			board.stock = stock
			board.bodies = bodies
			board.tips = tips
			board.mode = mode
			board.profile = profile
			board.show_adjacency = false
			board.idle_tint = false
			board.seams = {"seam_alpha":0.0, "hi_alpha":0.0, "empty_alpha":0.0}
			var grid := GridInventory.new(Vector2i(4, 6) if packed else Vector2i(3, 4), 1, packed)
			board.set_inventory(grid)
			panel.add_child(board)
			board.cell_px = 60 if packed else 80
			board.position = Vector2(x, 466 if packed else 84)
			if not packed:
				board.add_sword(IDS[0], Vector2i(0 if mode == 4 else 1, 0), 0)
				var can_use_side := grid.can_place_def(db.get_def("gold_nugget"), Vector2i(0, 2), 0)
				assert(can_use_side == (mode != 4))
				continue
			for r in [0, 3]:
				for col in [0, 2]:
					var bag := ItemInstance.create(db.get_def("lone_king_pack"))
					var ok := grid.place(bag, Vector2i(col, r), 1)
					assert(ok)
			board.add_sword(IDS[0], Vector2i(0, 0 if mode == 4 else 1), 1)
			board.add_sword(IDS[1], Vector2i(0, 3 if mode == 4 else 2), 3 if reverse else 1)
			for id in ["brass_compass", "gold_nugget", "silver_brooch", "dried_fruit", "glazed_inkstone", "jade_cicada", "pearl_pendant", "emerald", "salve", "roast_meat_1", "blood_ruby", "amethyst_geode", "dried_fruit", "silver_brooch", "gold_nugget", "brass_compass", "jade_cicada", "gold_nugget"]:
				var d := db.get_def(id)
				var fit := grid.find_first_fit(d, false)
				if fit.found:
					grid.place(ItemInstance.create(d), fit.origin)
			var extras := grid.items().size() - 6
			assert(extras == (11 if mode == 4 else 15))
			print(title, "  ", extras, " other items")
			board.queue_redraw()
	caption(panel, ("护手总宽 %.2f 格    /    " % WIDTHS[selected] if thickness else "背包试排    /    ") + ("反向错开护手" if reverse else "同向对齐护手") + "    ·    按相同顺序填入小件", 0, 418, SIZE.x, 18, "dfcaa8")
	for frame in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(args[-1])
	quit(result)
