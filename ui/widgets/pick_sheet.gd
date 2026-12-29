## 选牌时停在一张牌上弹出来的说明（作者 12-28：「不再让牌显示说明文字，只显示名字」，弹在牌旁边）：
## 一块纸上写牌名、说明、数字、「现在」、细则、第几层；纸下面跟着这张牌里的关键词各是什么意思，不用再去指。
## 不接鼠标：盖住了旁边的牌，那张照样指得到、点得到
class_name PickSheet
extends BoxContainer

const WIDTH := 336.0
const SLIP_WIDTH := 304.0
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
var _progress := 0.0
var _journal: bool
var _width := WIDTH


func _init(p_title: String, p_body: RichTextLabel, p_layer: String, journal := false) -> void:
	_journal = journal
	if journal:
		_width = SLIP_WIDTH
		p_body.custom_minimum_size.x = _width
		p_body.set_meta(&"journal_slip", true)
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
	if journal:
		_paper.draw.connect(preload("res://ui/game/journal/slip.gd").paper.bind(_paper))
	else:
		_paper.draw.connect(func(): PickCardTrim.paper(_paper))
	add_child(_paper)
	_page = UiTheme.vbox(GAP)
	_paper.add_child(_page)
	title = UiTheme.make_display(p_title, 30 if journal else TITLE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.custom_minimum_size.x = _width
	UiTheme.set_tone(title, UiTheme.TONE_LIGHT)
	if journal:
		var head := UiTheme.hbox(GAP)
		head.name = "Header"
		_page.add_child(head)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.custom_minimum_size.x = 0
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
	else:
		_page.add_child(title)
	var rule := PickCardTrim.Rule.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(_width, 8.0)
	_page.add_child(rule)
	body = p_body
	UiTheme.set_tone(body, UiTheme.TONE_LIGHT)
	_page.add_child(body)
	value = UiTheme.rich_block(_width, LevelPickPanel.BODY_SIZE, "")
	value.name = "Value"
	UiTheme.set_tone(value, UiTheme.TONE_LIGHT)
	_page.add_child(value)
	LevelPickPanel.lay_body(body, LevelPickPanel.BODY_SIZE, value, LevelPickPanel.BODY_SIZE)
	layer = UiTheme.make_label(p_layer, 30 if journal and p_layer.is_valid_ascii_identifier() else LevelPickPanel.LAYER_SIZE, LevelPickPanel.LAYER_INK)     # 层数跟牌名一样大；「留到下一次」这类字照旧小一号
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## 接在数字下面的一块（「现在」、磐石的预览）
func add_plate(plate: Control) -> void:
	_page.add_child(plate)


## 收尾：细则、第几层，和这张牌里的关键词（`{id: {"name", "text"}}`，[method CardTerms.dict]）
func finish(fine: String, terms: Dictionary) -> void:
	if fine != "":
		var note := UiTheme.make_wrapped(fine, FINE_SIZE, LevelPickPanel.LAYER_INK, _width)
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
	# 日与夜等词共用一段规则，保留两个题名，解释只排一次。
	var entries := {}
	var index := {}
	for id: String in terms:
		var desc := String(terms[id]["text"])
		# 状态词的第一行已是名称和类型，摘要从真正的效果起算。
		if id.begins_with("buff:") and desc.contains("\n"):
			desc = desc.split("\n", true, 1)[1]
		if desc != "" and index.has(desc):
			entries[index[desc]]["name"] += " · " + String(terms[id]["name"])
		else:
			index[desc] = id
			entries[id] = terms[id].duplicate()
			entries[id]["text"] = desc
	for id: String in entries:
		var plate := _term(HoverTip.term_parts(entries, id))
		_terms.add_child(plate)
		if _journal:
			var short := entries.duplicate()
			short[id] = entries[id].duplicate()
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
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2c2620")
	box.border_color = PickCardTrim.BRONZE
	box.set_border_width_all(1)
	if _journal:
		box.bg_color = Color("403329")
		box.border_color = Color("bb8752")
		box.border_width_left = 4
		box.shadow_size = 5
	box.set_content_margin_all(TERM_PAD)
	UiTheme.box_panel(plate, box)
	UiTheme.set_tone(plate, UiTheme.TONE_DARK)
	plate.add_child(UiTheme.rich_block(_width + (LevelPickPanel.TIP_PAD - TERM_PAD) * 2.0, 16 if _journal else TERM_SIZE, String(parts["bb"])))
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
	LevelPickPanel.fit_name(title, room_for_title)
	if _journal:
		title.add_theme_font_size_override("font_size", mini(UiTheme.sz(30), title.get_theme_font_size(&"font_size")))
	var now := find_child("NowText", true, false) as RichTextLabel
	if now != null:
		LevelPickPanel.lay_now(now, LevelPickPanel.NOW_SIZE)
	var px := 20 if _journal else LevelPickPanel.BODY_SIZE
	LevelPickPanel.lay_body(body, px, value, px)
	value.visible = value.text != ""
	var room := height - LevelPickPanel.TIP_PAD * 2.0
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


## 已获得的牌读当前层数，不加上选牌预览的下一层。
static func show_card(tip: HoverTip, level: LevelModule, cid: StringName, at: Vector2) -> void:
	var count := level.count_of(cid)
	var rank := TextTemplate.roman_letters(count) if count > 0 and not level.rules().is_qual(cid) else ""
	if String(level.rules().card(cid).get("upgrade_of", "")) != "":
		rank = UiText.t("level.upgrade")
	var found := CardTerms.found_in(level.card_text_full(cid), level, cid)
	show_skill(tip, at, level.title_of(cid), level.card_text(cid), rank, level.card_fine(cid), found, count, int(level.rules().card(cid).get("max", 0)))


static func show_skill(tip: HoverTip, at: Vector2, heading: String, raw: String, rank := "", fine := "", found: Array = [], step := 0, most := 0) -> void:
	if tip == null or tip.is_pinned():
		return
	var line := UiTheme.rich_block(SLIP_WIDTH, 20, "")
	line.set_meta(&"card_text", raw)
	line.set_meta(&"card_terms", found)
	line.set_meta(&"card_step", step)
	line.set_meta(&"card_most", most)
	var page := PickSheet.new(heading, line, rank, true)
	page.finish(fine, CardTerms.dict(found))
	tip.show_text("", at, page)
	page.fit(tip.get_viewport_rect().size.y - 100)


## 局内按钮的原生提示仍作键盘说明。指针停留时交给同屏 HoverTip 负责固定、避让和收起。
static func bind_button(screen: Control, button: Button, heading := "") -> void:
	button.mouse_entered.connect(func():
		var tip := screen.get("_tip") as HoverTip
		if tip == null or button.tooltip_text.is_empty():
			return
		var text := button.tooltip_text
		button.set_meta(&"skill_hint", text)
		button.tooltip_text = ""
		var raw := text if heading == "" else text.trim_prefix(heading).strip_edges()
		show_skill(tip, button.get_global_rect().end, button.text if heading == "" else heading, raw, "", "", CardTerms.found_in(raw)))
	button.mouse_exited.connect(func():
		if not button.has_meta(&"skill_hint"):
			return
		if button.tooltip_text == "":
			button.tooltip_text = button.get_meta(&"skill_hint")
		button.remove_meta(&"skill_hint")
		var tip := screen.get("_tip") as HoverTip
		if tip != null:
			tip.release())
