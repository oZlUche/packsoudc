## 选牌窗那张牌面的等比缩小版（作者 2027-01-02）：底、镶边、插画整张按比例缩，牌名按小牌另排，缩了也读得清。
## 只管画，不接鼠标；悬浮窗由宿主开
extends Control

const FULL := Vector2(LevelPickPanel.CARD_W, LevelPickPanel.CARD_H)
const RATIO := FULL.y / FULL.x
const NAME_MAX := 16
const NAME_MIN := 9
const BADGE := 20.0

var _trim: PickCardTrim
var _title := ""
var _count := 1


## [param count] 大于 1 时右上角写层数；升级过的质变由牌面自己的双层金菱标出
func _init(level: LevelModule, cid: StringName, wide: float, qual: bool, count: int = 1) -> void:
	name = "Mini"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(wide, roundf(wide * RATIO))
	_title = level.title_of(cid)
	_count = count
	var look := PickBackdrop.TEMPLE if qual else &""
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.show_behind_parent = true     # 牌名和层数画在牌面上头
	face.size = FULL
	face.scale = size / FULL
	_trim = PickCardTrim.new(look, level.god() if qual else &"")
	face.add_child(_trim)
	var tex := LevelPickPanel.card_icon(level, cid)
	var ink := Color.WHITE if tex == null or LevelPickPanel._colored(tex) else UiTheme.INK
	var art := PickArt.new(String(cid), tex, ink, look, String(level.rules().card(cid).get("upgrade_of", "")))
	art.shrink()
	art.position = Vector2.ONE * LevelPickPanel.CARD_PAD
	art.size = FULL - art.position * 2.0
	art.covered = LevelPickPanel.BAND_H
	face.add_child(art)
	add_child(face)


func light(on: bool) -> void:
	_trim.light(on)


func _draw() -> void:
	var pad := LevelPickPanel.CARD_PAD * size.x / FULL.x
	var font := UiPalette.cjk_font_bold()
	var room := size.x - pad * 2.0 - 4.0
	var px := mini(NAME_MAX, int(size.x / 5.0))
	while px > NAME_MIN and font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var strip := px + 10.0
	var shade := strip * LevelPickPanel.BAND_FADE
	draw_texture_rect(LevelPickPanel.band_shade(), Rect2(pad, size.y - pad - shade, size.x - pad * 2.0, shade), false)
	var wide := font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var fit := minf(1.0, room / wide)     # 缩到最小号还放不下（英文长名）就横向压窄，不切字
	draw_set_transform(Vector2((size.x - wide * fit) * 0.5, size.y - pad - 5.0 - font.get_descent(px) * 0.5), 0.0, Vector2(fit, 1.0))
	draw_string(font, Vector2.ZERO, _title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LevelPickPanel.BAND_INK)
	draw_set_transform(Vector2.ZERO)
	if _count > 1:
		var at := Vector2(size.x - 5.0, 5.0)
		draw_circle(at, BADGE * 0.5, UiTheme.STONE_INK, true, -1.0, true)
		draw_circle(at, BADGE * 0.5 - 1.5, UiTheme.STONE_BRASS, true, -1.0, true)
		var said := str(_count)
		var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, at + Vector2(-w * 0.5, 4.5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.STONE_INK)
