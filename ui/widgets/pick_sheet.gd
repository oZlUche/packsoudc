## 三种选牌共用横排说明。选牌时词条独立放在牌组上方，已取得的技能则随窗摆放。
class_name PickSheet
extends BoxContainer

## 横排正文的最大宽度，另留题名、内边距和栏间距。
const WIDTH := 900.0
const SLIP_WIDTH := 304.0
const GAP := 8
const PAD := 24
const INK := Color("534638")
const SLIP := preload("res://ui/game/journal/slip.gd")

var title: Label
var body: RichTextLabel
var value: RichTextLabel
var preview: RichTextLabel
var layer: Label
var _page: VBoxContainer
var _paper: PanelContainer
var _terms: GridContainer
var _progress := 0.0
var _owned: bool
var _group := Rect2()
var _above := 0.0
var _journal := false
var _head: VBoxContainer
var _details: GridContainer


func _init(p_title: String, p_body: RichTextLabel, p_layer: String, journal := false, owned := false) -> void:
	_owned = owned
	_journal = journal
	name = "Sheet"
	vertical = true
	add_theme_constant_override("separation", GAP)
	_paper = PanelContainer.new()
	_paper.name = "Paper"
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(PAD)
	box.content_margin_top = 18
	box.content_margin_bottom = 18
	UiTheme.box_panel(_paper, box)
	UiTheme.set_tone(_paper, UiTheme.TONE_LIGHT)
	if journal:
		_paper.draw.connect(SLIP.paper.bind(_paper))
	else:
		_paper.draw.connect(_stone)
	add_child(_paper)
	var row := UiTheme.hbox(24)
	_paper.add_child(row)
	_head = UiTheme.vbox(2)
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_head)
	title = UiTheme.make_display(p_title, 32)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	UiTheme.fixed_color(title, INK)
	_head.add_child(title)
	layer = UiTheme.make_label(p_layer, 30, LevelPickPanel.LAYER_INK)
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.visible = p_layer != ""
	_head.add_child(layer)
	_head.draw.connect(_leaves)
	_page = UiTheme.vbox(GAP)
	_page.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_page)
	body = p_body
	body.set_meta(&"journal_slip", true)
	UiTheme.set_tone(body, UiTheme.TONE_LIGHT)
	_page.add_child(body)
	value = UiTheme.rich_block(0, LevelPickPanel.BODY_SIZE, "")
	value.name = "Value"
	value.hide()
	_page.add_child(value)
	_details = GridContainer.new()
	_details.columns = 2
	_details.add_theme_constant_override("h_separation", 20)
	_details.add_theme_constant_override("v_separation", GAP)
	_page.add_child(_details)
	var lines := String(body.get_meta(&"card_text", "")).split("\n", false)
	_details.visible = not owned and lines.size() >= 4
	if _details.visible:
		body.set_meta(&"card_text", lines[0])
		for text in lines.slice(1):
			var item := UiTheme.rich_block(0)
			item.set_meta(&"card_text", text)
			item.set_meta(&"journal_slip", true)
			item.set_meta(&"card_terms", body.get_meta(&"card_terms", []))
			_details.add_child(item)


func _stone() -> void:
	var r := Rect2(Vector2.ZERO, _paper.size)
	var stone := StyleBoxFlat.new()
	stone.bg_color = Color("e2dcd1")
	stone.set_corner_radius_all(12)
	stone.set_border_width_all(2)
	stone.border_color = Color("999081")
	stone.shadow_size = 5
	stone.shadow_color = Color(0, 0, 0, 0.28)
	_paper.draw_style_box(stone, r)
	stone.shadow_size = 0
	stone.border_color = Color("faf3e6")
	_paper.draw_style_box(stone, r.grow(-3))
	_paper.draw_rect(r.grow(-10), Color("b9ae9e"), false, 1)


func _leaves() -> void:
	var p := Vector2(_head.size.x + 12, 0)
	_head.draw_line(p, p + Vector2(0, _head.size.y), Color("a89980"), 1.5)
	if _owned or _head.size.y < 84 or layer.visible or title.get_line_count() > 1:
		return
	for side in [-1, 1]:
		for i in 4:
			var a := _head.size * 0.5 + Vector2(side * (_head.size.x * 0.45 - absf(i - 1.5) * 4), 30 - i * 15)
			var v := Vector2(side * 9, -17)
			var d := v.orthogonal().normalized() * 4
			_head.draw_colored_polygon(PackedVector2Array([a, a + v * 0.5 + d, a + v, a + v * 0.5 - d]), Color("667054"))


func add_plate(plate: Control) -> void:
	_page.add_child(plate)


func finish(fine: String, terms: Dictionary) -> void:
	if fine != "":
		var note := UiTheme.make_wrapped(fine, 17, LevelPickPanel.LAYER_INK, 0)
		note.name = "Fine"
		_page.add_child(note)
	_terms = GridContainer.new()
	_terms.name = "Terms"
	_terms.top_level = not _owned
	_terms.visible = not terms.is_empty()
	_terms.add_theme_constant_override("h_separation", GAP)
	_terms.add_theme_constant_override("v_separation", GAP)
	if not _owned:
		_terms.resized.connect(_move_terms)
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
		var plate := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color("312b25")
		box.border_color = Color("bb9867")
		box.set_border_width_all(1)
		box.border_width_left = 4
		box.set_content_margin_all(10)
		UiTheme.box_panel(plate, box)
		UiTheme.set_tone(plate, UiTheme.TONE_DARK)
		_terms.add_child(plate)
		var short := entries.duplicate()
		short[id] = entries[id].duplicate()
		var text := String(short[id]["text"])
		var end := RegEx.create_from_string(r"。|[.!?](?=\s|$)|\n").search(text)
		if end != null:
			short[id]["text"] = text.left(end.get_end()).strip_edges()
		var label := UiTheme.rich_block(0, 18)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.set_meta(&"full", HoverTip.term_parts(entries, id)["bb"].replace("\n", "　"))
		label.set_meta(&"brief", HoverTip.term_parts(short, id)["bb"].replace("\n", "　"))
		UiTheme.set_rich(label, label.get_meta(&"brief"))
		plate.add_child(label)
		plate.draw.connect(_draw_progress.bind(plate))
	_quiet(self)


static func _quiet(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children(true):
		_quiet(c)


## 富文本换字号时，容器最小尺寸会晚一帧更新。
static func _tall(box: Node) -> float:
	var total := 0.0
	for child: Control in box.get_children():
		if child.visible:
			var rich := child as RichTextLabel
			total += GAP + (float(rich.get_content_height()) if rich else child.get_combined_minimum_size().y)
	return maxf(0, total - GAP)


func fit(height: float) -> void:
	var span := minf(680 if _owned else 1230, get_viewport_rect().size.x - 56 if is_inside_tree() else 1200)
	var head := floorf(span * (0.28 if _owned else 0.21))
	var _width := minf(WIDTH, span - head - PAD * 2 - 24)
	_head.custom_minimum_size = Vector2(head, 66 if _owned else 94)
	LevelPickPanel.fit_name(title, head - (0 if layer.visible or _owned else 48))
	var px_title := mini(UiTheme.sz(25 if _owned else 32), title.get_theme_font_size(&"font_size"))
	title.add_theme_font_size_override("font_size", px_title)
	var wide := title.get_theme_font(&"font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px_title).x > head
	title.clip_text = not wide
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	title.custom_minimum_size.x = head
	layer.add_theme_font_size_override("font_size", UiTheme.sz(30 if layer.text.is_valid_ascii_identifier() else 17))
	layer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = _width
	var now := find_child("NowText", true, false) as RichTextLabel
	if now != null:
		now.custom_minimum_size.x = _width - 2 * LevelPickPanel.NOW_PAD
		LevelPickPanel.lay_now(now, LevelPickPanel.NOW_SIZE)
	var fine := find_child("Fine", true, false) as Label
	if fine != null:
		fine.custom_minimum_size.x = _width
	if preview != null:
		preview.custom_minimum_size.x = _width
	var px := 18 if _owned else 22
	while true:
		LevelPickPanel.lay_body(body, px)
		for item: RichTextLabel in _details.get_children():
			item.custom_minimum_size.x = floorf((_width - 20) / 2)
			LevelPickPanel.lay_body(item, px)
		if px <= 18 or _tall(_page) + 36 <= height:
			break
		px -= 1
	_terms.columns = clampi(_terms.get_child_count(), 1, 2 if _owned else 3)
	var area := span if _owned else minf(span, 770.0 * _terms.columns)
	for plate in _terms.get_children():
		var label := plate.get_child(0) as RichTextLabel
		label.custom_minimum_size.x = floorf((area + GAP) / _terms.columns) - GAP - 20
	_terms.reset_size()


func place_terms(group: Rect2, reserved := 0.0) -> void:
	_group = group
	_above = reserved
	if has_terms():
		_terms.reset_size()
		_move_terms()


func _move_terms() -> void:
	if not is_inside_tree() or not _group.has_area():
		return
	var end := _group.position.y - 36 - _above
	_terms.scale = Vector2.ONE * minf(1, maxf(1, end - 8) / maxf(1, _terms.size.y))
	var span := _terms.size * _terms.scale
	var y := (end + (40 if _journal else 116) - span.y) / 2
	_terms.global_position = Vector2((get_viewport_rect().size.x - span.x) / 2, minf(y, end - span.y)).floor()


func contains_point(point: Vector2) -> bool:
	return get_global_rect().has_point(point) or (has_terms() and _terms.get_global_rect().has_point(point))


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
	if not has_terms():
		return
	pin_progress(0.0)
	for plate in _terms.get_children():
		var label := plate.get_child(0) as RichTextLabel
		UiTheme.set_rich(label, label.get_meta(&"full" if pinned else &"brief"))
	_terms.reset_size()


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
	var line := UiTheme.rich_block(0)
	line.set_meta(&"card_text", raw)
	line.set_meta(&"card_terms", found)
	line.set_meta(&"card_step", step)
	line.set_meta(&"card_most", most)
	var page := PickSheet.new(heading, line, rank, true, true)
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
