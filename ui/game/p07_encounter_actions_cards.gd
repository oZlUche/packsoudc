## P07-L1-16: the hero's role cards under the normal cards of a normal pick (「留一手」 takes the pick; the six dodge
## cards show their preview read-only until their effects are wired). A key opens and closes
## the row; the cards share the one pick with the normal cards. Same parchment face as the level cards, ribbon
## 「角色」. Shown only when the pick on show offers any ([method P07EncounterActions.role_offer]); the page keeps the
## pick's identity it was built for, so an old page is refused when the pick has moved on.
class_name P07EncounterActionsCards
extends VBoxContainer

var panel: LevelPickPanel = null
## The normal pick this row was built for ("" = none)
var up := ""
var opened := false
var _key: Button = null
var _row: HFlowContainer = null
## Cards a line (seven would not fit one: four, then three)
const PER_LINE := 4
const GAP := 16


func _init(p_panel: LevelPickPanel) -> void:
	panel = p_panel
	name = "RoleCards"
	alignment = BoxContainer.ALIGNMENT_CENTER
	_key = UiTheme.flat_key("", UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, Vector2(220, 36), 15)
	_key.name = "RoleKey"
	_key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_key.pressed.connect(func(): toggle())
	add_child(_key)
	_row = UiTheme.hflow(GAP)
	_row.name = "RoleRow"
	_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_row.custom_minimum_size.x = PER_LINE * LevelPickPanel.CARD_W + (PER_LINE - 1) * GAP
	add_child(_row)
	visible = false


## Rebuild for the pick on show (the panel's rebuild calls it)
func refresh() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	var level := panel.level if panel != null else null
	var id := P07EncounterActions.up_id(level)
	if id != up:
		opened = false     # another pick: starts folded
	up = id
	var offer := P07EncounterActions.role_offer(level) if level != null else ([] as Array[String])
	visible = not offer.is_empty()
	if not visible:
		return
	_key.text = "%s %s · %s" % [P07EncounterActions.tx("role_key"), "▼" if opened else "▶", str(offer.size())]
	_key.tooltip_text = P07EncounterActions.tx("role_note")
	_row.visible = opened
	if not opened:
		return
	for card in offer:
		_row.add_child(make(level.run_state(), card, func(): panel.choose_role(card)))


func toggle() -> void:
	opened = not opened
	refresh()


func cards() -> Array[Control]:
	var out: Array[Control] = []
	for c in _row.get_children():
		if not c.is_queued_for_deletion():
			out.append(c as Control)
	return out


func key() -> Button:
	return _key


## One role card face (name Role_<card>); [param on_press] takes it
static func make(run: RunState, card: String, on_press: Callable) -> Button:
	var face_text := P07EncounterActions.card_face(run, card)
	var w := LevelPickPanel.CARD_W
	var btn := Button.new()
	btn.name = "Role_" + card
	btn.custom_minimum_size = Vector2(w, LevelPickPanel.CARD_H)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(on_press)
	var face := PanelContainer.new()
	face.name = "Face"
	UiTheme.box_panel(face, UiTheme.art_box(LevelPickPanel.ART_CARD))
	UiTheme.set_tone(face, UiTheme.TONE_LIGHT)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(face)
	var medal := TextureRect.new()
	medal.name = "Medallion"
	medal.texture = UiTheme.art_cached(LevelPickPanel.ART_MEDALLION)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.position = Vector2((w - LevelPickPanel.MEDALLION) / 2.0, LevelPickPanel.MEDALLION_TOP)
	medal.size = Vector2.ONE * LevelPickPanel.MEDALLION
	btn.add_child(medal)
	var col := UiTheme.vbox(6)
	col.position = Vector2(14, LevelPickPanel.MEDALLION_TOP + LevelPickPanel.MEDALLION + 8)
	col.size = Vector2(w - 28, 0)
	UiTheme.set_tone(col, UiTheme.TONE_LIGHT)
	btn.add_child(col)
	var title := UiTheme.make_display(String(face_text["name"]), 22)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = w - 28
	col.add_child(title)
	var body := UiTheme.make_label(String(face_text["body"]), 13, UiTheme.INK)
	body.name = "Body"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = w - 28
	col.add_child(body)
	if not bool(face_text["live"]):
		btn.disabled = true     # effect not wired yet: read-only, the pick is not spent
		btn.tooltip_text = P07EncounterActions.tx("preview")
		face.modulate = Color(1, 1, 1, 0.72)
		var note := UiTheme.make_label(P07EncounterActions.tx("preview"), 12, UiTheme.INK_SOFT)
		note.name = "Preview"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.custom_minimum_size.x = w - 28
		col.add_child(note)
	var ribbon := PanelContainer.new()
	ribbon.name = "Ribbon"
	UiTheme.box_panel(ribbon, UiTheme.art_box("level/ribbon_explore"))
	ribbon.position = Vector2((w - LevelPickPanel.RIBBON.x) / 2.0, -LevelPickPanel.RIBBON_OUT)
	ribbon.custom_minimum_size = LevelPickPanel.RIBBON
	var tag := UiTheme.make_label(P07EncounterActions.tx("role_ribbon"), 14, Color.WHITE)
	tag.name = "Tag"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if tag.has_meta(&"dark_color"):
		tag.remove_meta(&"dark_color")     # dark ribbon: white text, not the panel's ink swap
	ribbon.add_child(tag)
	btn.add_child(ribbon)
	ribbon.resized.connect(func(): ribbon.position.x = (w - ribbon.size.x) / 2.0)
	col.resized.connect(func(): btn.custom_minimum_size.y = maxf(LevelPickPanel.CARD_H, col.position.y + col.size.y + 14.0))
	for c in [face, medal, col, title, body, ribbon, tag] + col.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return btn
