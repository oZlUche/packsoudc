## 选牌时停在一张牌上弹出来的说明（作者 12-28：「不再让牌显示说明文字，只显示名字」，弹在牌旁边）：
## 一块纸上写牌名、说明、数字、「现在」、细则、第几层；纸下面跟着这张牌里的关键词各是什么意思，不用再去指。
## 不接鼠标：盖住了旁边的牌，那张照样指得到、点得到
class_name PickSheet
extends BoxContainer

const WIDTH := 336.0
const GAP := 8
const TITLE := 32
const TERM_PAD := 12
const TERM_SIZE := 17
const FINE_SIZE := 16

var title: Label
var body: RichTextLabel
var value: RichTextLabel
var preview: RichTextLabel
var layer: Label
var _page: VBoxContainer
var _paper: PanelContainer
var _terms: VBoxContainer


func _init(p_title: String, p_body: RichTextLabel, p_layer: String) -> void:
	name = "Sheet"
	vertical = true
	add_theme_constant_override("separation", GAP)
	_paper = PanelContainer.new()
	_paper.name = "Paper"
	_paper.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(LevelPickPanel.TIP_PAD)
	UiTheme.box_panel(_paper, box)
	UiTheme.set_tone(_paper, UiTheme.TONE_LIGHT)
	_paper.draw.connect(func(): PickCardTrim.paper(_paper))
	add_child(_paper)
	_page = UiTheme.vbox(GAP)
	_paper.add_child(_page)
	title = UiTheme.make_display(p_title, TITLE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.custom_minimum_size.x = WIDTH
	UiTheme.set_tone(title, UiTheme.TONE_LIGHT)
	_page.add_child(title)
	var rule := PickCardTrim.Rule.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(WIDTH, 8.0)
	_page.add_child(rule)
	body = p_body
	UiTheme.set_tone(body, UiTheme.TONE_LIGHT)
	_page.add_child(body)
	value = UiTheme.rich_block(WIDTH, LevelPickPanel.BODY_SIZE, "")
	value.name = "Value"
	UiTheme.set_tone(value, UiTheme.TONE_LIGHT)
	_page.add_child(value)
	LevelPickPanel.lay_body(body, LevelPickPanel.BODY_SIZE, value, LevelPickPanel.BODY_SIZE)
	layer = UiTheme.make_label(p_layer, LevelPickPanel.LAYER_SIZE, LevelPickPanel.LAYER_INK)
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## 接在数字下面的一块（「现在」、磐石的预览）
func add_plate(plate: Control) -> void:
	_page.add_child(plate)


## 收尾：细则、第几层，和这张牌里的关键词（`{id: {"name", "text"}}`，[method CardTerms.dict]）
func finish(fine: String, terms: Dictionary) -> void:
	if fine != "":
		var note := UiTheme.make_wrapped(fine, FINE_SIZE, LevelPickPanel.LAYER_INK, WIDTH)
		note.name = "Fine"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_page.add_child(note)
	_page.add_child(layer)
	_terms = UiTheme.vbox(GAP)
	_terms.name = "Terms"
	_terms.visible = not terms.is_empty()
	add_child(_terms)
	for id: String in terms:
		_terms.add_child(_term(HoverTip.term_parts(terms, id)))
	_quiet(self)


## 一个关键词：深底，和别处的说明窗一样
func _term(parts: Dictionary) -> PanelContainer:
	var plate := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2c2620")
	box.border_color = PickCardTrim.BRONZE
	box.set_border_width_all(1)
	box.set_content_margin_all(TERM_PAD)
	UiTheme.box_panel(plate, box)
	UiTheme.set_tone(plate, UiTheme.TONE_DARK)
	plate.add_child(UiTheme.rich_block(WIDTH + (LevelPickPanel.TIP_PAD - TERM_PAD) * 2.0, TERM_SIZE, String(parts["bb"])))
	return plate


static func _quiet(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children(true):     # 富文本自带的滚动条也算
		_quiet(c)


## 定字号：说明放不下 [param height] 就一号一号缩；关键词接在下面还放得下就接着，放不下另起一栏
func fit(height: float) -> void:
	LevelPickPanel.fit_name(title, WIDTH)
	layer.visible = layer.text != ""
	var now := find_child("NowText", true, false) as RichTextLabel
	if now != null:
		LevelPickPanel.lay_now(now, LevelPickPanel.NOW_SIZE)
	var px := LevelPickPanel.BODY_SIZE
	LevelPickPanel.lay_body(body, px, value, px)
	value.visible = value.text != ""
	var room := height - LevelPickPanel.TIP_PAD * 2.0
	var at := px
	while at > LevelPickPanel.BODY_MIN and (_tall(_page) > room or (at > px - LevelPickPanel.BREAK_TRIES and _broken())):
		at -= 1
		LevelPickPanel.lay_body(body, at)
	vertical = _tall(_page) + _terms_tall() <= room


## 这一栏里各块加起来多高（富文本的高要排过才准，直接问它）
static func _tall(box: Node) -> float:
	var out := 0.0
	for c: Control in box.get_children():
		if c.visible:
			var rich := c as RichTextLabel
			out += GAP + (float(rich.get_content_height()) if rich != null else c.get_combined_minimum_size().y)
	return out


func _terms_tall() -> float:
	var out := 0.0
	for plate in _terms.get_children():
		out += GAP + TERM_PAD * 2.0 + (plate.get_child(0) as RichTextLabel).get_content_height()
	return out


## 句子里放大的数字把一行撑过了宽，引擎自己又断了一次
func _broken() -> bool:
	return body.get_line_count() > body.get_parsed_text().count("\n") + 1
