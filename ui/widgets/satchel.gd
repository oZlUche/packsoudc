## 整套皮囊底板（232 的五件皮料，作者 12-25 要回）：包身、两只侧环、翻盖、提手连扣带，摆位照 `assets/ui/bag/layout.json`。
## 本控件的矩形 = 里面那块内容，皮边、翻盖、提手都画在矩形外，跟着大小伸缩，不接鼠标。
## 搜索 / 战利品屏的背包（[ContainerScreen]）和按 B 的背包窗（[BagWindow]）共用
class_name Satchel
extends Control

const DIR := "res://assets/ui/bag/"
## 翻盖看得见的那条：左上比内容高出、伸出多少，多高（切图上下另有一圈影子）
const FLAP_AT := Vector2(-40, -34)
const FLAP_H := 80.0

var body: NinePatchRect
var flap: NinePatchRect
var _crest: TextureRect
var _rings: Array[TextureRect] = []


## 凸出矩形外多少（左 / 上 = position，右 / 下 = size），同 [member FloatingWindow.outset]
static func overhang() -> Rect2:
	var o: Dictionary = UiTheme.art_meta("bag/layout")["outset"]
	return Rect2(o["left"], o["top"], o["right"], o["bottom"])


func _init() -> void:
	name = "Satchel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lay := UiTheme.art_meta("bag/layout")
	body = UiTheme.nine_rect(_art(lay, "body"), lay["body"]["patch_margin"])
	add_child(body)
	for right in [false, true]:
		var ring := _piece(_art(lay, "tab"))
		ring.flip_h = right
		_rings.append(ring)
	flap = UiTheme.nine_rect(_art(lay, "flap"), lay["flap"]["patch_margin"])
	add_child(flap)
	_crest = _piece(_art(lay, "crest"))
	resized.connect(_place.bind(lay))
	_place(lay)


func _art(lay: Dictionary, id: String) -> Texture2D:
	return EventImage.load_texture(DIR + String(lay[id]["file"]))


func _piece(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _place(lay: Dictionary) -> void:
	body.position = _v2(lay["body"]["at"])
	body.size = size + _v2(lay["body"]["grow"])
	_rings[0].position = _v2(lay["tab"]["left_at"])
	_rings[1].position = Vector2(size.x - 6.0, _rings[0].position.y)
	flap.position = _v2(lay["flap"]["at"])
	flap.size = Vector2(size.x + float(lay["flap"]["grow_x"]), flap.texture.get_height())
	_crest.position = Vector2(floorf(size.x * 0.5) - 150.0, -100.0)


static func _v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])
