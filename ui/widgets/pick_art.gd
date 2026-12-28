## 选牌的卡面图（作者 12-28：「给未来的卡面图片预留位置」）。有 `assets/ui/level/face_<牌 id>.png` 就铺满，
## 多出来的从四边裁；还没画的先用底色和这张牌的图标占着
class_name PickArt
extends Control

const FACE := "level/face_%s"
const INK := Color("4a3210")
const LINE := Color(1.0, 0.92, 0.70, 0.45)
const PLAIN: Array[Color] = [Color("d9c08a"), Color("8a6a3c")]
const TEMPLE: Array[Color] = [Color("e2b765"), Color("7a4d1c")]
const STARS: Array[Color] = [Color("6f79c4"), Color("23265c")]
const MEDAL := 0.56     # 占位的圆章占短边几成
const ICON := 0.67     # 图标占圆章几成

## 牌名遮住下沿多高：占位的圆章放在露出来的那块正中
var covered := 0.0
var _face: Texture2D
var _icon: Texture2D
var _icon_ink := Color.WHITE
var _back: GradientTexture2D


func _init(card_id: String, icon: Texture2D, icon_ink: Color, look: StringName) -> void:
	name = "Art"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiTheme.has_art(FACE % card_id):
		_face = UiTheme.art_cached(FACE % card_id)
	_icon = icon
	_icon_ink = icon_ink
	var tint := TEMPLE if look == PickBackdrop.TEMPLE else STARS if look == PickBackdrop.STARS else PLAIN
	var shade := Gradient.new()
	shade.set_color(0, tint[0])
	shade.set_color(1, tint[1])
	_back = GradientTexture2D.new()
	_back.gradient = shade
	_back.fill = GradientTexture2D.FILL_RADIAL
	_back.fill_from = Vector2(0.5, 0.42)
	_back.fill_to = Vector2(0.5, 1.15)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if _face != null:
		var full := _face.get_size()
		var part := size / maxf(size.x / full.x, size.y / full.y)
		draw_texture_rect_region(_face, r, Rect2((full - part) * 0.5, part))
	else:
		draw_texture_rect(_back, r, false)
		var side := minf(size.x, size.y) * MEDAL
		_centered(UiTheme.art_cached(LevelPickPanel.ART_MEDALLION), Vector2.ONE * side, Color.WHITE)
		if _icon != null:
			var most := _icon.get_size()
			_centered(_icon, most * (side * ICON / maxf(most.x, most.y)), _icon_ink)
	draw_rect(r.grow(-5.0), LINE, false, 1.0)
	draw_rect(r, INK, false, 2.0)


func _centered(tex: Texture2D, wide: Vector2, color: Color) -> void:
	if tex != null:
		draw_texture_rect(tex, Rect2((size - Vector2(0.0, covered) - wide) * 0.5, wide), false, color)
