## 石碑只接管牌的装饰，按钮、牌名、层数、试摆和悬浮页沿用原选牌组件。
extends Control

const GARDEN := preload("res://assets/ui/level/carve/garden.png")
const SEED := preload("res://assets/ui/level/carve/seed.png")
## 底纹按角色名找同名的图，没有就用 common
const PATTERN := "res://assets/ui/level/carve/%s.svg"
var pattern: Texture2D
const TAG := preload("res://assets/ui/level/carve/tag.png")
const TAG_INK := Color("615c54")
var face: Texture2D
var region: Rect2
var rim := ColorRect.new()
var carved := false


func _init(btn: Button, cid: StringName, role: String, tag_text: String) -> void:
	name = "StoneFace"
	var own := PATTERN % role
	pattern = load(own if role != "" and ResourceLoader.exists(own) else PATTERN % "common")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(self)
	btn.move_child(self, 0)
	size = btn.custom_minimum_size
	btn.get_node("Trim").hide()
	btn.get_node("Band").hide()
	var art := btn.get_node("Art") as PickArt
	match cid:
		&"card_gardener_campfire":
			face = GARDEN
			region = Rect2(887, 0, 886, 857)
		&"card_gardener_transplant":
			face = GARDEN
			region = Rect2(0, 33, 887, 854)
		&"card_gardener_saveseed":
			face = SEED
			region = Rect2(0, 0, 1248, 1238)
	art.visible = face == null
	art.position = Vector2(18, 30)
	art.size = size - Vector2(36, 110)
	art.covered = 0
	var title := btn.get_node("Title") as Label
	UiTheme.fixed_color(title, Color("413f35"))
	rim.mouse_filter = MOUSE_FILTER_IGNORE
	rim.material = ShaderMaterial.new()
	rim.material.shader = preload("res://ui/game/carve/rim.gdshader")
	rim.size = Vector2(374, 494)
	rim.position = Vector2(-21, -32)
	rim.scale = size / Vector2(332, 440)
	rim.position *= rim.scale
	add_child(rim)
	var ribbon := btn.get_node_or_null("Ribbon") as PanelContainer
	if UiText.lang == "zh":
		if ribbon:
			ribbon.hide()
		var tag := TextureRect.new()
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		var advance := btn.name == "AdvanceEntry" or cid in [LevelPickPanel.ADVANCE_PARALLEL, LevelPickPanel.ADVANCE_SERIES,
				LevelPickPanel.SCAVENGER_SALVO, LevelPickPanel.SCAVENGER_GUARD]
		tag.texture = preload("res://assets/ui/level/carve/advance.png") if advance else TAG
		tag.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tag.size = Vector2(64, 32)
		tag.position = Vector2(155, 17)
		tag.material = ShaderMaterial.new()
		tag.material.shader = preload("res://ui/game/carve/engraving.gdshader")
		rim.add_child(tag)
	elif ribbon:
		UiTheme.box_panel(ribbon, StyleBoxEmpty.new())
		var label := ribbon.get_child(0) as Label
		UiTheme.typeface(UiTheme.fixed_color(label, TAG_INK), null, 14)
	else:     # 开局的小牌没有类别条，字直接写在牌子上（CHK-1225-98）
		var mark := UiTheme.typeface(UiTheme.fixed_color(UiTheme.make_label(tag_text, 14), TAG_INK), null, roundi(14 * rim.scale.x))
		mark.name = "Tag"
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.size = Vector2(size.x, 32.0 * rim.scale.y)
		mark.position.y = -15.0 * rim.scale.y     # 和中文的字同一高度
		add_child(mark)
	btn.mouse_entered.connect(_light.bind(true))
	btn.mouse_exited.connect(_light.bind(false))


func use_carved_frame() -> void:
	carved = true
	# 留下分类文字，取消原来叠加在石槽上的第二层浮雕。
	rim.material = null
	rim.color = Color.TRANSPARENT
	queue_redraw()


func _light(on: bool) -> void:
	modulate = Color(1.09, 1.08, 1.04) if on else Color.WHITE


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0., size / Vector2(332, 440))
	if carved:
		# 沿凿槽内缘裁切底纹，顶部绕开分类铭牌。
		var edge := PackedVector2Array([
			Vector2(24, 17), Vector2(102, 17), Vector2(111, 25), Vector2(221, 25),
			Vector2(230, 17), Vector2(308, 17), Vector2(323, 32), Vector2(323, 408),
			Vector2(308, 423), Vector2(24, 423), Vector2(9, 408), Vector2(9, 32)
		])
		var uv := PackedVector2Array()
		for point in edge:
			uv.append((point - Vector2(9, 17)) / Vector2(314, 406))
		draw_colored_polygon(edge, Color.WHITE, uv, pattern)
	else:
		draw_texture_rect(pattern, Rect2(Vector2(13, 13), Vector2(306, 414)), false)
	if face:
		var extent := region.size * minf(288.0 / region.size.x, 294.0 / region.size.y)
		draw_texture_rect_region(face, Rect2(Vector2(166, 198) - extent * .5, extent), region)
