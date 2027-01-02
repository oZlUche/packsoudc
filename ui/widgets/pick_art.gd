## 选牌的卡面图（作者 12-28：「给未来的卡面图片预留位置」）。有 `assets/ui/level/face_<牌 id>.png` 就显示，
## 多出来的从四边裁；还没画的在纸上画这张牌的图标
class_name PickArt
extends Control

const FACE := "level/face_%s"
const INK := Color("4a3210")
const LINE := Color(1.0, 0.92, 0.70, 0.45)
## 这批厚涂原画带暖白底，单独去底，避免误伤旧版满幅插画的高光。
const CUTOUT := preload("res://ui/widgets/pick_cutout.tres")
const IVORY_FACES := [
	"card_carry", "card_next_search", "card_rest", "card_vitality",
	"god_earth_dig",
]
const MEDAL := 0.56     # 占位的圆章占短边几成
const ICON := 0.67     # 图标占圆章几成

## 牌名遮住下沿多高：占位的圆章放在露出来的那块正中
var covered := 0.0
var item_face: Texture2D
var _framed := true
var _upgraded := false
var _temple := false
var _face: Texture2D
var _icon: Texture2D
var _icon_ink := Color.WHITE


func _init(card_id: String, icon: Texture2D, icon_ink: Color, _look: StringName, base_card: String = "") -> void:
	name = "Art"
	_framed = _look != PickBackdrop.STARS
	# 神殿进阶牌始终保留双层金菱。仅在缺少独立插画时回退到原牌。
	_temple = _look == PickBackdrop.TEMPLE
	_upgraded = _temple and base_card != ""
	if _upgraded and not UiTheme.has_art(FACE % card_id):
		card_id = base_card
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiTheme.has_art(FACE % card_id):
		_face = UiTheme.art_cached(FACE % card_id)
		if card_id in IVORY_FACES:
			material = CUTOUT
	_icon = icon
	_icon_ink = icon_ink


## 缩成小牌时用：原图没有多级缩略，直接缩会发花，先备一份带缩略的
func shrink() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _face == null:
		return
	if not _small_faces.has(_face):
		var img := _face.get_image()
		if img == null or img.is_empty():
			return
		if img.is_compressed():
			img.decompress()
		img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps()
		_small_faces[_face] = ImageTexture.create_from_image(img)
	_face = _small_faces[_face]


static var _small_faces: Dictionary[Texture2D, Texture2D] = {}


func place_in_basket() -> void:
	_framed = false
	size = Vector2(226, 226)
	pivot_offset = size * 0.5
	position = Vector2(154, 138) - pivot_offset


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if item_face != null:
		# 甄选的材料有横有竖，在牌名上方完整显示。
		var space := size - Vector2(0, covered)
		var full := item_face.get_size()
		var fit := full * minf(space.x / full.x, space.y / full.y) * 0.88
		draw_texture_rect(item_face, Rect2((space - fit) * 0.5, fit), false)
	elif _face != null:
		var full := _face.get_size()
		# 开局六列的窄牌也保留插画两侧的留白。
		var scale_x := size.x / full.x
		var scale_y := size.y / full.y
		if _temple and scale_x < scale_y:
			var fit := full * scale_x
			draw_texture_rect(_face, Rect2((size - fit) * 0.5, fit), false)
		else:
			var part := size / maxf(scale_x, scale_y)
			draw_texture_rect_region(_face, r, Rect2((full - part) * 0.5, part))
	else:
		var side := minf(size.x, size.y) * MEDAL
		_centered(UiTheme.art_cached(LevelPickPanel.ART_MEDALLION), Vector2.ONE * side, Color.WHITE)
		if _icon != null:
			var most := _icon.get_size()
			_centered(_icon, most * (side * ICON / maxf(most.x, most.y)), _icon_ink)
	if not _framed:
		return
	draw_rect(r.grow(-5.0), LINE, false, 1.0)
	draw_rect(r, INK, false, 2.0)
	if _upgraded:
		var at := Vector2(0.90 * size.x, 0.10 * size.y)
		PickCardTrim.diamond(self, at, size.x * 0.063, INK, Color("cb933a"))
		PickCardTrim.diamond(self, at, size.x * 0.036, Color("edb850"), Color("fff0b0"))


func _centered(tex: Texture2D, wide: Vector2, color: Color) -> void:
	if tex != null:
		draw_texture_rect(tex, Rect2((size - Vector2(0.0, covered) - wide) * 0.5, wide), false, color)
