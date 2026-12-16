extends RefCounted

## One small offscreen pass per resolution, shared by every draw command.
## ItemPainter still controls the item's position, tint, rotation and draw order.
const EFFECT := preload("res://ui/inventory/blood_ruby.gdshader")
static var _passes := {}

static func texture_for(canvas: CanvasItem, source: Texture2D) -> Texture2D:
	if not canvas.is_inside_tree() or DisplayServer.get_name() == "headless":
		return source
	var px := source.get_width()
	var layer: SubViewport = _passes.get(px)
	if not is_instance_valid(layer):
		layer = SubViewport.new()
		layer.name = "BloodRuby%d" % px
		layer.size = Vector2i.ONE*px
		layer.disable_3d = true
		layer.transparent_bg = true
		layer.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		var gem := Sprite2D.new()
		gem.centered = false
		gem.texture = source
		var effect := ShaderMaterial.new()
		effect.shader = EFFECT
		gem.material = effect
		layer.add_child(gem)
		_passes[px] = layer
		canvas.get_tree().root.add_child.call_deferred(layer)
	return layer.get_texture()
