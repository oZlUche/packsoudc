## 石碑只接管牌的装饰，按钮、牌名、层数、试摆和悬浮页沿用原选牌组件。
extends Control

const GARDEN := preload("res://assets/ui/level/carve/garden.png")
const SEED := preload("res://assets/ui/level/carve/seed.png")
const PATTERNS := {
	"andreus": preload("res://assets/ui/level/carve/andreus.svg"),
	"astrologer": preload("res://assets/ui/level/carve/astrologer.svg"),
	"brutus": preload("res://assets/ui/level/carve/brutus.svg"),
	"collector": preload("res://assets/ui/level/carve/collector.svg"),
	"common": preload("res://assets/ui/level/carve/common.svg"),
	"gambler": preload("res://assets/ui/level/carve/gambler.svg"),
	"marcus": preload("res://assets/ui/level/carve/marcus.svg"),
	"mechanist": preload("res://assets/ui/level/carve/mechanist.svg"),
	"merchant": preload("res://assets/ui/level/carve/merchant.svg"),
	"gardener": preload("res://assets/ui/level/carve/pattern.svg"),
	"scavenger": preload("res://assets/ui/level/carve/scavenger.svg"),
	"tamer": preload("res://assets/ui/level/carve/tamer.svg"),
}
var pattern: Texture2D
const TAG := preload("res://assets/ui/level/carve/tag.png")
var face: Texture2D
var region: Rect2


func _init(btn: Button, cid: StringName, role: String) -> void:
	pattern = PATTERNS.get(role, PATTERNS.common)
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
	title.add_theme_color_override("font_color", Color("413f35"))
	var rim := ColorRect.new()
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
		tag.texture = preload("res://assets/ui/level/carve/advance.png") if btn.name == "AdvanceEntry" else TAG
		tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tag.size = Vector2(64, 32)
		tag.position = Vector2(155, 17)
		tag.material = ShaderMaterial.new()
		tag.material.shader = preload("res://ui/game/carve/engraving.gdshader")
		rim.add_child(tag)
	elif ribbon:
		ribbon.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var label := ribbon.get_child(0) as Label
		label.add_theme_color_override("font_color", Color("615c54"))
		label.add_theme_font_size_override("font_size", 14)
	btn.mouse_entered.connect(_light.bind(true))
	btn.mouse_exited.connect(_light.bind(false))


func _light(on: bool) -> void:
	modulate = Color(1.09, 1.08, 1.04) if on else Color.WHITE


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0., size / Vector2(332, 440))
	draw_texture_rect(pattern, Rect2(Vector2(13, 13), Vector2(306, 414)), false)
	if face:
		var extent := region.size * minf(288.0 / region.size.x, 294.0 / region.size.y)
		draw_texture_rect_region(face, Rect2(Vector2(166, 198) - extent * .5, extent), region)
