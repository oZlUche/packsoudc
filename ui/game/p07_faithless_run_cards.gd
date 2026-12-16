## P07-L1-04: Andreus's own cards on the level pick panel, next to the general cards of a normal qual slot. Same
## parchment face as the level cards (medallion, name, rules); the ribbon reads 「专属」.
class_name P07FaithlessRunCards
extends RefCounted


## Own cards for the pick on show of [param panel]'s run, added after the general cards in [param row]. Returns the cards
## added (name "Own_<id>")
static func add_to(panel: LevelPickPanel, row: Container) -> Array[Control]:
	var out: Array[Control] = []
	var run := panel.level.run_state() if panel != null and panel.level != null else null
	if run == null:
		return out
	for cid in P07FaithlessRun.shown(run):
		var card := make(cid, func(): panel.choose_own(cid))
		row.add_child(card)
		out.append(card)
	return out


## One own card face; [param on_press] takes it
static func make(cid: String, on_press: Callable) -> Button:
	var w := LevelPickPanel.CARD_W
	var btn := Button.new()
	btn.name = "Own_" + cid
	btn.custom_minimum_size = Vector2(w, LevelPickPanel.CARD_H)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(on_press)
	var face := PanelContainer.new()
	face.name = "Face"
	UiTheme.box_panel(face, UiTheme.art_box(LevelPickPanel.ART_CARD))
	UiTheme.set_tone(face, UiTheme.TONE_LIGHT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(face)
	var medal := TextureRect.new()
	medal.name = "Medallion"
	medal.texture = UiTheme.art_cached(LevelPickPanel.ART_MEDALLION)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.position = Vector2((w - LevelPickPanel.MEDALLION) / 2.0, LevelPickPanel.MEDALLION_TOP)
	medal.size = Vector2.ONE * LevelPickPanel.MEDALLION
	btn.add_child(medal)
	if UiTheme.has_art(P07FaithlessRun.card_icon(cid)):     # QA-Faithless-Choice：圆章里放这张牌的图，不留空圈（同通用牌的放法）
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = UiTheme.art_cached(P07FaithlessRun.card_icon(cid))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = UiTheme.INK
		icon.position = Vector2.ONE * (LevelPickPanel.MEDALLION - LevelPickPanel.ICON) / 2.0
		icon.size = Vector2.ONE * LevelPickPanel.ICON
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.add_child(icon)
	var col := UiTheme.vbox(6)
	col.position = Vector2(14, LevelPickPanel.MEDALLION_TOP + LevelPickPanel.MEDALLION + 8)
	col.size = Vector2(w - 28, 0)
	UiTheme.set_tone(col, UiTheme.TONE_LIGHT)
	btn.add_child(col)
	var title := UiTheme.make_display(P07FaithlessRun.card_name(cid), 22)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = w - 28
	col.add_child(title)
	var kind := UiTheme.make_label(P07FaithlessRun.card_kind(cid), 13, LevelPickPanel.LAYER_INK)     # QA-Faithless-Choice：常驻 / 主动
	kind.name = "Kind"
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kind.custom_minimum_size.x = w - 28
	col.add_child(kind)
	var body := UiTheme.make_label(P07FaithlessRun.card_rules(cid), 12, UiTheme.INK)
	body.name = "Body"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = w - 28
	col.add_child(body)
	var ribbon := PanelContainer.new()
	ribbon.name = "Ribbon"
	UiTheme.box_panel(ribbon, UiTheme.art_box("level/ribbon_explore"))
	ribbon.position = Vector2((w - LevelPickPanel.RIBBON.x) / 2.0, -LevelPickPanel.RIBBON_OUT)
	ribbon.custom_minimum_size = LevelPickPanel.RIBBON
	var tag := UiTheme.make_label(P07FaithlessRun.tx("ribbon"), 14, Color.WHITE)
	tag.name = "Tag"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if tag.has_meta(&"dark_color"):
		tag.remove_meta(&"dark_color")     # dark ribbon: white text, not the panel's ink swap
	ribbon.add_child(tag)
	btn.add_child(ribbon)
	ribbon.resized.connect(func(): ribbon.position.x = (w - ribbon.size.x) / 2.0)
	col.resized.connect(func(): btn.custom_minimum_size.y = maxf(LevelPickPanel.CARD_H, col.position.y + col.size.y + 14.0))     # long rules: the card grows down
	for c in [face, medal, col, title, kind, body, ribbon, tag]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return btn
