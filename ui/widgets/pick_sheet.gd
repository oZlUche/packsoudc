## 选牌时停在一张牌上弹出来的说明（作者 12-28：「不再让牌显示说明文字，只显示名字」，弹在牌旁边）：
## 一块纸上写牌名、说明、数字、「现在」、细则、第几层；纸下面跟着这张牌里的关键词各是什么意思，不用再去指。
## 不接鼠标：盖住了旁边的牌，那张照样指得到、点得到
class_name PickSheet
extends BoxContainer

const WIDTH := 336.0
const SLIP_WIDTH := 336.0
const GAP := 8
const Slip := preload("res://ui/game/journal/slip.gd")
const SLIP_PAD := 15
const SLIP_TERM_PAD := 10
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
var _progress := 0.0
var _journal: bool
var _ribbon: String
var _effects: VBoxContainer
var _width := WIDTH


func _init(p_title: String, p_body: RichTextLabel, p_layer: String, journal := false, ribbon := "attr") -> void:
	_journal = journal
	_ribbon = ribbon
	if journal:
		_width = SLIP_WIDTH
		p_body.custom_minimum_size.x = _width
		p_body.set_meta(&"journal_slip", true)
	name = "Sheet"
	vertical = true
	UiTheme.spacing(self, 5 if journal else GAP)
	_paper = PanelContainer.new()
	_paper.name = "Paper"
	_paper.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(SLIP_PAD if journal else LevelPickPanel.TIP_PAD)
	if journal:
		box.content_margin_top = 10
		box.content_margin_bottom = 12
	UiTheme.box_panel(_paper, box)
	UiTheme.set_tone(_paper, UiTheme.TONE_DARK if journal else UiTheme.TONE_LIGHT)
	if journal:
		_paper.draw.connect(Slip.paper.bind(_paper, _ribbon))
	else:
		_paper.draw.connect(func(): PickCardTrim.paper(_paper))
	add_child(_paper)
	_page = UiTheme.vbox(4 if journal else GAP)
	_paper.add_child(_page)
	title = UiTheme.make_display(p_title, Slip.FONT_SIZE if journal else TITLE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.custom_minimum_size.x = _width
	UiTheme.set_tone(title, UiTheme.TONE_DARK if journal else UiTheme.TONE_LIGHT)
	if journal:
		UiTheme.fixed_color(title, Color("ffefd6"))
		var head := UiTheme.hbox(GAP)
		head.name = "Header"
		_page.add_child(head)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.custom_minimum_size.x = 0
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
	else:
		_page.add_child(title)
	if journal:
		var hairline := ColorRect.new()
		hairline.name = "Rule"
		hairline.color = Color("c4a47b80")
		hairline.custom_minimum_size = Vector2(_width, 1.3)
		_page.add_child(hairline)
	else:
		var rule := PickCardTrim.Rule.new()
		rule.name = "Rule"
		rule.custom_minimum_size = Vector2(_width, 8.0)
		_page.add_child(rule)
	body = p_body
	UiTheme.set_tone(body, UiTheme.TONE_DARK if journal else UiTheme.TONE_LIGHT)
	if journal:
		body.add_theme_color_override("default_color", Color("ddc7aa"))
	_page.add_child(body)
	value = UiTheme.rich_block(_width, LevelPickPanel.BODY_SIZE, "")
	value.name = "Value"
	UiTheme.set_tone(value, UiTheme.TONE_LIGHT)
	_page.add_child(value)
	LevelPickPanel.lay_body(body, LevelPickPanel.BODY_SIZE, value, LevelPickPanel.BODY_SIZE)
	layer = UiTheme.make_label(p_layer, Slip.FONT_SIZE if journal and p_layer.is_valid_ascii_identifier() else LevelPickPanel.LAYER_SIZE, LevelPickPanel.LAYER_INK)     # 层数跟牌名一样大；「留到下一次」这类字照旧小一号
	if journal:
		UiTheme.fixed_color(layer, Color("ddc7aa"))
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## 空列表或超长说明仍走原来的正文缩排。
func add_effects(rows: VBoxContainer) -> void:
	_effects = rows
	body.hide()
	_page.add_child(rows)


## 接在数字下面的一块（「现在」、磐石的预览）
func add_plate(plate: Control) -> void:
	_page.add_child(plate)


## 收尾：细则、第几层，和这张牌里的关键词（`{id: {"name", "text"}}`，[method CardTerms.dict]）
func finish(fine: String, terms: Dictionary) -> void:
	if fine != "":
		var note := UiTheme.make_wrapped(fine, FINE_SIZE, LevelPickPanel.LAYER_INK, _width)
		if _journal:
			UiTheme.fixed_color(note, Color("ddc7aa"))
		note.name = "Fine"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _journal else HORIZONTAL_ALIGNMENT_CENTER
		_page.add_child(note)
	if _journal and layer.get_combined_minimum_size().x < _width * 0.45:
		_page.get_node("Header").add_child(layer)
	else:
		_page.add_child(layer)
	_terms = UiTheme.vbox(GAP)
	_terms.name = "Terms"
	_terms.visible = not terms.is_empty()
	add_child(_terms)
	for id: String in terms:
		var plate := _term(HoverTip.term_parts(terms, id))
		_terms.add_child(plate)
		if _journal:
			var short := terms.duplicate()
			short[id] = terms[id].duplicate()
			var text := String(short[id]["text"])
			var end := RegEx.create_from_string(r"。|[.!?](?=\s|$)|\n").search(text)
			if end != null:
				short[id]["text"] = text.left(end.get_end()).strip_edges()
			var label := plate.get_child(0) as RichTextLabel
			label.set_meta(&"full", label.text)
			label.set_meta(&"brief", HoverTip.term_parts(short, id)["bb"])
			UiTheme.set_rich(label, label.get_meta(&"brief"))
			plate.draw.connect(_draw_progress.bind(plate))
	_quiet(self)


## 一个关键词：深底，和别处的说明窗一样
func _term(parts: Dictionary) -> PanelContainer:
	var plate := PanelContainer.new()
	var pad := SLIP_TERM_PAD if _journal else TERM_PAD
	var inset := SLIP_PAD if _journal else LevelPickPanel.TIP_PAD
	if _journal:
		var empty := StyleBoxEmpty.new()
		empty.set_content_margin_all(pad)
		UiTheme.box_panel(plate, empty)
		plate.draw.connect(Slip.paper.bind(plate, _ribbon, true))
	else:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("2c2620")
		box.border_color = PickCardTrim.BRONZE
		box.set_border_width_all(1)
		box.set_content_margin_all(pad)
		UiTheme.box_panel(plate, box)
	UiTheme.set_tone(plate, UiTheme.TONE_DARK)
	plate.add_child(UiTheme.rich_block(_width + (inset - pad) * 2.0, 16 if _journal else TERM_SIZE, String(parts["bb"])))
	return plate


static func _quiet(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children(true):     # 富文本自带的滚动条也算
		_quiet(c)


## 定字号：说明放不下 [param height] 就一号一号缩；关键词接在下面还放得下就接着，放不下另起一栏
func fit(height: float) -> void:
	layer.visible = layer.text != ""
	var room_for_title := _width
	if layer.visible and layer.get_parent() == title.get_parent():
		room_for_title -= layer.get_combined_minimum_size().x + GAP
	LevelPickPanel.fit_name(title, room_for_title, UiTheme.sz(Slip.FONT_SIZE) if _journal else 999)
	var now := find_child("NowText", true, false) as RichTextLabel
	if now != null:
		LevelPickPanel.lay_now(now, LevelPickPanel.NOW_SIZE)
	var px := 20 if _journal else LevelPickPanel.BODY_SIZE
	LevelPickPanel.lay_body(body, px, value, px)
	value.visible = value.text != ""
	var room := height - LevelPickPanel.TIP_PAD * 2.0
	if _effects != null:
		_effects.show()
		body.hide()
		if _tall(_page) > room:
			_effects.hide()
			body.show()
	var at := px
	while at > LevelPickPanel.BODY_MIN and (_tall(_page) > room or (not _journal and at > px - LevelPickPanel.BREAK_TRIES and _broken())):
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


func has_terms() -> bool:
	return _terms != null and _terms.visible


func pin_progress(progress: float) -> void:
	_progress = progress
	for plate in _terms.get_children():
		plate.queue_redraw()


func _draw_progress(plate: Control) -> void:
	if _progress > 0.0:
		HoverTip.draw_pin_line(plate, HoverTip.ring_points(Rect2(Vector2.ZERO, plate.size), _progress))


func pin_terms(pinned: bool) -> void:
	if not _journal or not has_terms():
		return
	pin_progress(0.0)
	for plate in _terms.get_children():
		var label := plate.get_child(0) as RichTextLabel
		UiTheme.set_rich(label, label.get_meta(&"full" if pinned else &"brief"))
	fit(get_viewport_rect().size.y - LevelPickPanel.TIP_EDGE * 2.0)
