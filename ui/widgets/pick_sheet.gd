## 选牌页右边那块说明板上的一页（作者 12-28：「不再让牌显示说明文字，只显示名字」）：牌名、说明、数字、「现在」、第几层。
## 每张牌一页，指着哪张显示哪页。字放不下先缩说明；[param with_art] 时上面多出来的地方摆这张牌的图
class_name PickSheet
extends VBoxContainer

const WIDTH := 336.0
const GAP := 8
const TITLE := 32
const TITLE_H := 46.0
const ART_LEAST := 120.0     # 剩的地方不到这么高就不摆图

var title: Label
var body: RichTextLabel
var value: RichTextLabel
var layer: Label
var art: PickArt = null
var _space: Control


func _init(p_title: String, p_body: RichTextLabel, p_layer: String, p_art: PickArt = null) -> void:
	name = "Sheet"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", GAP)
	art = p_art
	if art != null:
		art.name = "Art"
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_child(art)
	title = UiTheme.make_display(p_title, TITLE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.custom_minimum_size = Vector2(WIDTH, TITLE_H)
	UiTheme.set_tone(title, UiTheme.TONE_LIGHT)
	add_child(title)
	var rule := PickCardTrim.Rule.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(WIDTH, 8.0)
	add_child(rule)
	body = p_body
	UiTheme.set_tone(body, UiTheme.TONE_LIGHT)
	add_child(body)
	value = UiTheme.rich_block(WIDTH, LevelPickPanel.BODY_SIZE, "")
	value.name = "Value"
	UiTheme.set_tone(value, UiTheme.TONE_LIGHT)
	add_child(value)
	_space = Control.new()
	_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_space.visible = art == null
	add_child(_space)
	layer = UiTheme.make_label(p_layer, LevelPickPanel.LAYER_SIZE, LevelPickPanel.LAYER_INK)
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(layer)


## 接在数字下面的一块（「现在」、磐石的预览）
func add_plate(plate: Control) -> void:
	add_child(plate)
	move_child(plate, _space.get_index())


## 按这块板有多高定字号；说明缩到最小还放不下的，由外面的滚动框接着
func fit(height: float) -> void:
	LevelPickPanel.fit_name(title, WIDTH)
	layer.visible = layer.text != ""
	var px := LevelPickPanel.BODY_SIZE
	LevelPickPanel.lay_body(body, px, value, px)
	value.visible = value.text != ""
	var now := find_child("NowText", true, false) as RichTextLabel
	if now != null:
		LevelPickPanel.lay_now(now, LevelPickPanel.NOW_SIZE)
	var at := px
	while at > LevelPickPanel.BODY_MIN and (_need() > height or (at > px - LevelPickPanel.BREAK_TRIES and _broken())):
		at -= 1
		LevelPickPanel.lay_body(body, at)
		if now != null and at < LevelPickPanel.NOW_SIZE:     # 说明已经比「现在」那块小了：一起缩
			LevelPickPanel.lay_now(now, at)
	if art != null:
		art.visible = height - _need() - GAP >= ART_LEAST
		_space.visible = not art.visible


## 除了图，这一页要多高
func _need() -> float:
	var out := 0.0
	for c: Control in get_children():
		if c == art or c == _space or not c.visible:
			continue
		out += GAP + ((c as RichTextLabel).get_content_height() if c is RichTextLabel else c.get_combined_minimum_size().y)
	return out


## 句子里放大的数字把一行撑过了宽，引擎自己又断了一次
func _broken() -> bool:
	return body.get_line_count() > body.get_parsed_text().count("\n") + 1
