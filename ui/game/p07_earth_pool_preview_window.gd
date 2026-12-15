## P07-1H practice window: preview excluding ONE earth normal card. Marked "preview only, does not
## affect the run". Left: this sample's earth cards (options to click, then the protected and the
## not-drawable ones with the reason). Right: the default drawable range vs. the range with the draft's
## card excluded ([P07EarthPoolPreview]), the card's real effect text, what stays protected.
## Click a name to preview, click it again to cancel, click another to replace; [restore default].
## Sample tabs re-validate the draft (a card that is not an option there is dropped, never moved to
## another card). Closing destroys the draft. Never draws, writes a ban, uses a reroll or removal.
## Opened only by tools/p07/earth_pool_preview.gd and tests (no pantheon entry). Text lives in
## [constant TEXT].
class_name P07EarthPoolPreviewWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 112, 520, 534)
const REPORT_RECT := Rect2(570, 112, 588, 534)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")

const TEXT := {
	"title": {"zh": "大地 · 牌池预览（演练）", "en": "Earth · card pool preview (practice)"},
	"badge": {"zh": "仅预览，不影响出征", "en": "Preview only, does not affect the run"},
	"sample": {"zh": "样例：", "en": "Sample:"},
	"s_default": {"zh": "刚开局", "en": "Fresh run"},
	"s_prereq": {"zh": "前置已拿", "en": "Prerequisites taken"},
	"s_all_quals": {"zh": "质变拿完", "en": "All quals taken"},
	"d_default": {"zh": "还没有拿过牌", "en": "no card taken yet"},
	"d_prereq": {"zh": "支柱、压缩和每张质变都拿过一次", "en": "pillar, compress and every qual taken once"},
	"d_all_quals": {"zh": "质变和升级全拿完，质变位改出通用牌", "en": "every qual and upgrade taken; qual slots show generic cards"},
	"restore": {"zh": "恢复默认", "en": "Restore default"},
	"back": {"zh": "返回", "en": "Back"},
	"h_options": {"zh": "可以暂时排除（点名字预览，再点一次取消）", "en": "May be excluded (click a name to preview, again to cancel)"},
	"h_protected": {"zh": "受保护，不能排除", "en": "Protected, cannot be excluded"},
	"h_unavailable": {"zh": "现在抽不到", "en": "Not drawable now"},
	"h_quals": {"zh": "质变牌（%d 张）只在质变位出现，不在这里排除：%s", "en": "Qual cards (%d) only show on qual slots and are not excluded here: %s"},
	"h_ups": {"zh": "质变升级（%d 张）只在质变位出现，不在这里排除：%s", "en": "Qual upgrades (%d) only show on qual slots and are not excluded here: %s"},
	"row": {"zh": "%s：%s", "en": "%s: %s"},
	"none": {"zh": "无", "en": "none"},
	# protection reasons
	"p_qual": {"zh": "关键质变牌", "en": "key qual card"},
	"p_upgrade": {"zh": "质变升级", "en": "qual upgrade"},
	"p_prereq": {"zh": "%s还要先拿到它", "en": "%s still needs it first"},
	"p_guaranteed": {"zh": "已拿的%s保证每次普通选牌都出这类牌", "en": "%s (taken) guarantees this kind in every normal pick"},
	"p_forced": {"zh": "下一次质变位必定是它", "en": "the next qual slot is always this card"},
	"p_repick": {"zh": "改信后的重选还没选完", "en": "faith-change repicks are still owed"},
	"p_last": {"zh": "它是唯一还能抽到的大地普通牌", "en": "it is the only earth normal card still drawable"},
	"p_short": {"zh": "排除它，每次普通选牌就摆不满 %d 张", "en": "without it a normal pick could not show %d cards"},
	# not drawable reasons (EarthPool.why_not)
	"u_removed": {"zh": "这一局已经移除", "en": "removed in this run"},
	"u_taken": {"zh": "已经拿过（只能拿一次）", "en": "already taken (once only)"},
	"u_max": {"zh": "已经拿满", "en": "already at its limit"},
	"u_after": {"zh": "要先拿到%s", "en": "needs %s first"},
	"u_base": {"zh": "要先拿到质变%s", "en": "needs the qual %s first"},
	"u_excluded": {"zh": "和已拿的%s互斥", "en": "excluded by %s (taken)"},
	"u_other_god": {"zh": "这一局奉的不是大地之神", "en": "this run does not follow the earth god"},
	"u_when": {"zh": "条件还没满足", "en": "its condition is not met yet"},
	"u_requires": {"zh": "背包里还没有它需要的东西", "en": "the bag lacks what it needs"},
	"u_other": {"zh": "现在抽不到", "en": "not drawable now"},
	# report
	"r_sample": {"zh": "样例：%s（%s）", "en": "Sample: %s (%s)"},
	"r_god": {"zh": "奉大地之神", "en": "follows the earth god"},
	"r_pick": {"zh": "下一次普通选牌：每次摆 %d 张", "en": "Next normal pick: shows %d cards"},
	"r_default": {"zh": "默认可抽：%d 张（大地 %d · 通用 %d）", "en": "Default drawable: %d (earth %d · generic %d)"},
	"r_no_draft": {"zh": "草稿：没有排除（默认）", "en": "Draft: nothing excluded (default)"},
	"r_draft": {"zh": "草稿：暂时排除%s（这次最多 %d 张）", "en": "Draft: excluding %s for now (at most %d this time)"},
	"r_after": {"zh": "预览可抽：%d 张（大地 %d · 通用 %d）", "en": "Preview drawable: %d (earth %d · generic %d)"},
	"r_gone": {"zh": "少掉：%s", "en": "Gone: %s"},
	"r_added": {"zh": "新增：%s", "en": "Added: %s"},
	"r_shown": {"zh": "每次摆出：%d 张 → %d 张", "en": "Cards shown per pick: %d → %d"},
	"r_qual": {"zh": "质变位：不变（%d 张）", "en": "Qual slot: unchanged (%d)"},
	"r_qual_generic": {"zh": "质变位：改出通用牌，不变（%d 张）", "en": "Qual slot: shows generic cards, unchanged (%d)"},
	"r_generic": {"zh": "通用牌 %d 张：不在这次可排除的范围", "en": "Generic cards (%d): not excludable here"},
	"r_effect": {"zh": "%s的效果：%s", "en": "%s does: %s"},
	"r_still": {"zh": "仍受保护：", "en": "Still protected:"},
	"r_note": {"zh": "这里只对照可抽的范围，不代表下一次会抽到哪张。关掉窗口，草稿就丢掉。",
		"en": "This only compares what can be drawn; it does not say which card comes next. Closing the window drops the draft."},
	"n_not_earth": {"zh": "这一局奉的不是大地之神：没有可以排除的大地牌，保持默认。", "en": "This run does not follow the earth god: no earth card to exclude, default kept."},
	"n_none": {"zh": "现在没有能安全排除的大地牌，保持默认。", "en": "No earth card can be safely excluded right now; default kept."},
	# one-line answers to a click
	"f_protected": {"zh": "%s受保护（%s），草稿没有改动", "en": "%s is protected (%s); draft unchanged"},
	"f_unavailable": {"zh": "%s现在抽不到（%s），草稿没有改动", "en": "%s is not drawable now (%s); draft unchanged"},
	"f_generic": {"zh": "%s是通用牌，不在这次可排除的范围，草稿没有改动", "en": "%s is a generic card, not excludable here; draft unchanged"},
	"f_unknown": {"zh": "找不到这张牌，草稿没有改动", "en": "No such card; draft unchanged"},
	"f_dropped": {"zh": "换了样例：%s在这里不能排除，草稿恢复默认", "en": "Sample switched: %s cannot be excluded here, draft back to default"},
	"f_cancel": {"zh": "取消了排除%s", "en": "No longer excluding %s"},
	"f_restored": {"zh": "已恢复默认", "en": "Default restored"},
}

## Samples in tab order: [{key: String (s_* / d_* suffix), lv: LevelModule}]; the window only reads them
var samples: Array = []
## Shown sample index
var at := 0
var draft: P07EarthPoolPreview.Draft = null
## Option keys of the shown sample: card id -> Button
var option_keys: Dictionary = {}
var tab_keys: Array[Button] = []
var restore_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
## Called once on close
var on_close := Callable()
## Last click's one-line answer (top of the report; cleared by the next action)
var flash := ""
var _badge: Label = null
var _list: VBoxContainer = null
var _report: Label = null
var _closed := false


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Open on [param host] over [param p_samples] ([{key, lv}]); null when there is nothing to show
static func open(host: Node, p_samples: Array) -> P07EarthPoolPreviewWindow:
	if host == null or p_samples.is_empty():
		return null
	var w := P07EarthPoolPreviewWindow.new()
	w.samples = p_samples
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	draft = P07EarthPoolPreview.Draft.new(lv())
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	content_scale_size = DESIGN
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Control.new()
	stone.add_child(bg)
	_badge = _label(bg, Vector2(26, 12), Vector2(1128, 36), 20, GOLD)
	_badge.text = tx("badge")
	var tabs := UiTheme.hbox(10)
	tabs.name = "Samples"
	tabs.position = Vector2(26, 56)
	bg.add_child(tabs)
	var lead := Label.new()
	UiTheme.label(lead, 17, INK)
	lead.text = tx("sample")
	lead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tabs.add_child(lead)
	for i in samples.size():
		var k := i
		var b := StoneChip.make(tx("s_" + String(samples[i]["key"])), func(): select_sample(k))
		tab_keys.append(b)
		tabs.add_child(b)
	var left := ScrollContainer.new()
	left.name = "Cards"
	left.position = LIST_RECT.position
	left.size = LIST_RECT.size
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(left)
	_list = UiTheme.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_list)
	var right := ScrollContainer.new()
	right.name = "Report"
	right.position = REPORT_RECT.position
	right.size = REPORT_RECT.size
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(right)
	_report = _label(right, Vector2.ZERO, Vector2.ZERO, 18, INK)
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls = UiTheme.hbox(14)
	controls.position = Vector2(26, 660)
	bg.add_child(controls)
	restore_key = UiTheme.make_stone_button(tx("restore"), restore_default)
	controls.add_child(restore_key)
	back_key = UiTheme.make_stone_button(tx("back"), close_preview, true)
	controls.add_child(back_key)
	close_requested.connect(close_preview)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


## The shown sample's level module (read-only)
func lv() -> LevelModule:
	return samples[at]["lv"] as LevelModule if at >= 0 and at < samples.size() else null


#region actions
## Click a card name: preview / cancel / replace. Refusals leave the draft as it was
func pick(cid: StringName) -> Dictionary:
	if draft == null or draft.is_closed():
		return {}
	var was := draft.ban
	var got := draft.pick(cid)
	match String(got["reason"]):
		P07EarthPoolPreview.R_PREVIEW:
			flash = ""
		P07EarthPoolPreview.R_DEFAULT:
			flash = tx("f_cancel") % card_name(was)
		P07EarthPoolPreview.R_PROTECTED:
			flash = tx("f_protected") % [card_name(cid), why_text(String(got["why"]), cid)]
		P07EarthPoolPreview.R_UNAVAILABLE:
			flash = tx("f_unavailable") % [card_name(cid), why_text(String(got["why"]), cid)]
		P07EarthPoolPreview.R_NOT_EARTH_CARD:
			flash = tx("f_generic") % card_name(cid)
		_:
			flash = tx("f_unknown")
	_refresh()
	return got


## Back to the default pool
func restore_default() -> void:
	if draft == null or draft.is_closed():
		return
	draft.clear()
	flash = tx("f_restored")
	_refresh()


## Show sample [param i]; the draft is re-validated there. Returns the dropped id (&"" = kept)
func select_sample(i: int) -> StringName:
	if draft == null or draft.is_closed() or i < 0 or i >= samples.size():
		return &""
	at = i
	var dropped := draft.rebind(lv())
	flash = tx("f_dropped") % card_name(dropped) if dropped != &"" else ""
	_refresh()
	return dropped


## Close: the draft is destroyed (nothing is kept anywhere)
func close_preview() -> void:
	if _closed:
		return
	_closed = true
	if draft != null:
		draft.close()
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


## Everything the left column says (headings, option keys, protected and not-drawable rows)
func list_text() -> String:
	var parts: PackedStringArray = []
	if _list != null:
		for c in _list.get_children():
			if c is Label:
				parts.append((c as Label).text)
			for k in c.get_children():
				if k is Button:
					parts.append((k as Button).text)
	return "\n".join(parts)


#region text
## Real card name in the current language (never the id unless the content lacks it)
func card_name(cid: StringName) -> String:
	var def: RunBuffDef = lv().card_def(cid) if lv() != null else null
	var shown := Names.of(def) if def != null else ""
	return "【%s】" % shown if shown != "" and UiText.lang == "zh" else (shown if shown != "" else String(cid))


## The card's effect line, no BBCode
func effect_of(cid: StringName) -> String:
	return Glossary.strip_bbcode(lv().card_text(cid)) if lv() != null else ""


func _names(ids: Array) -> String:
	var parts: PackedStringArray = []
	for cid in ids:
		parts.append(card_name(StringName(cid)))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


func _needed(cid: StringName) -> Array:
	for row in draft.info.get("rows", []):
		if StringName(row["id"]) == cid:
			return row["needed_by"]
	return []


## Card [param cid]'s protection (P_*) or not-drawable ([method EarthPool.why_not]) reason in player words
func why_text(why: String, cid: StringName) -> String:
	match why:
		P07EarthPoolPreview.P_QUAL:
			return tx("p_qual")
		P07EarthPoolPreview.P_UPGRADE:
			return tx("p_upgrade")
		P07EarthPoolPreview.P_PREREQ:
			return tx("p_prereq") % _names(_needed(cid))
		P07EarthPoolPreview.P_FORCED:
			return tx("p_forced")
		P07EarthPoolPreview.P_GUARANTEED:
			return tx("p_guaranteed") % card_name(_guarantor(cid))
		P07EarthPoolPreview.P_REPICK:
			return tx("p_repick")
		P07EarthPoolPreview.P_LAST:
			return tx("p_last")
		P07EarthPoolPreview.P_SHORT:
			return tx("p_short") % int(draft.info.get("choices", 3))
		"removed", "taken", "max", "other_god":
			return tx("u_" + why)
	var tail := why.get_slice(":", 1)
	if why.begins_with("after:"):
		return tx("u_after") % card_name(StringName(tail))
	if why.begins_with("base:"):
		return tx("u_base") % card_name(StringName(tail))
	if why.begins_with("excluded_by:"):
		return tx("u_excluded") % card_name(StringName(tail))
	if why.begins_with("when:"):
		return tx("u_when")
	if why.begins_with("requires:"):
		return tx("u_requires")
	return tx("u_other")


func _guarantor(cid: StringName) -> StringName:
	return StringName(String(lv().rules().card(cid).get("guaranteed_by", ""))) if lv() != null else &""


func _row_text(row: Dictionary) -> String:
	var cid := StringName(row["id"])
	return tx("row") % [card_name(cid), why_text(String(row["reason"]), cid)]


## The whole right column
func report_text() -> String:
	var s: Dictionary = draft.info
	var lines: Array[String] = []
	if flash != "":
		lines.append(flash)
		lines.append("")
	var key := String(samples[at]["key"])
	lines.append(tx("r_sample") % [tx("s_" + key), tx("d_" + key)])
	if not bool(s.get("earth", false)):
		lines.append(tx("n_not_earth"))
		lines.append("")
		lines.append(tx("r_note"))
		return "\n".join(lines)
	lines.append(tx("r_pick") % int(s["choices"]))
	var r := lv().rules()
	var res := draft.result()
	var before: Array = res["before"]
	lines.append(tx("r_default") % [before.size(), _earth_n(r, before), before.size() - _earth_n(r, before)])
	if draft.ban == &"":
		lines.append(tx("r_no_draft"))
	else:
		var after: Array = res["after"]
		lines.append(tx("r_draft") % [card_name(draft.ban), P07EarthPoolPreview.LIMIT])
		lines.append(tx("r_after") % [after.size(), _earth_n(r, after), after.size() - _earth_n(r, after)])
		lines.append(tx("r_gone") % _names(res["gone"]))
		lines.append(tx("r_added") % _names(res["added"]))
		lines.append(tx("r_shown") % [int(res["shown_before"]), int(res["shown_after"])])
	var qual: Array = res["qual_after"]
	lines.append((tx("r_qual") if lv().has_qual_pool() else tx("r_qual_generic")) % qual.size())
	lines.append(tx("r_generic") % (s["generic"] as Array).size())
	if draft.ban != &"":
		lines.append("")
		lines.append(tx("r_effect") % [card_name(draft.ban), effect_of(draft.ban)])
	if String(s["note"]) == P07EarthPoolPreview.N_NONE:
		lines.append("")
		lines.append(tx("n_none"))
	var still: Array[String] = []
	for row in s["rows"]:
		if String(row["state"]) == P07EarthPoolPreview.PROTECTED and String(row["pool"]) == "normal":
			still.append(_row_text(row))
	if not still.is_empty():
		lines.append("")
		lines.append(tx("r_still"))
		lines.append_array(still)
	lines.append("")
	lines.append(tx("r_note"))
	return "\n".join(lines)


static func _earth_n(r: LevelRules, ids: Array) -> int:
	var n := 0
	for cid in ids:
		if r.god_of(StringName(cid)) == EarthPool.GOD:
			n += 1
	return n
#endregion


#region layout
func _label(parent_node: Node, pos: Vector2, box: Vector2, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = box
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(label, px, ink)
	parent_node.add_child(label)
	return label


func _line(text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.label(label, px, ink)
	label.text = text
	_list.add_child(label)
	return label


func _refresh() -> void:
	if _list == null or draft == null:
		return
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == at)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	option_keys.clear()
	var s: Dictionary = draft.info
	var options: Array[Dictionary] = []
	var guarded: Array[Dictionary] = []
	var unavailable: Array[Dictionary] = []
	var quals: Array[StringName] = []
	var ups: Array[StringName] = []
	for row in s.get("rows", []):
		var group := String(row["group"])
		if group == "hidden":
			continue
		if String(row["state"]) == P07EarthPoolPreview.OPTION:
			options.append(row)
		elif String(row["pool"]) == "qual" and String(row["state"]) == P07EarthPoolPreview.PROTECTED and String(row["reason"]) in [P07EarthPoolPreview.P_QUAL, P07EarthPoolPreview.P_UPGRADE]:
			(ups if group == "upgrade" else quals).append(StringName(row["id"]))
		elif String(row["state"]) == P07EarthPoolPreview.PROTECTED:
			guarded.append(row)
		elif String(row["pool"]) == "normal":
			unavailable.append(row)
	if not bool(s.get("earth", false)):
		_line(tx("n_not_earth"), 17, INK)
	else:
		_line(tx("h_options"), 17, GOLD)
		if options.is_empty():
			_line(tx("n_none"), 16, DIM)
		var flow := HFlowContainer.new()
		flow.name = "Options"
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(flow)
		for row in options:
			var cid := StringName(row["id"])
			var b := StoneChip.make(card_name(cid), func(): pick(cid))
			b.set_pressed_no_signal(draft.ban == cid)
			option_keys[cid] = b
			flow.add_child(b)
		if not guarded.is_empty():
			_line(tx("h_protected"), 17, GOLD)
			for row in guarded:
				_line(_row_text(row), 16, INK)
		if not quals.is_empty():
			_line(tx("h_quals") % [quals.size(), _names(quals)], 16, DIM)
		if not ups.is_empty():
			_line(tx("h_ups") % [ups.size(), _names(ups)], 16, DIM)
		if not unavailable.is_empty():
			_line(tx("h_unavailable"), 17, GOLD)
			for row in unavailable:
				_line(_row_text(row), 16, DIM)
	restore_key.disabled = draft.ban == &""
	_report.text = report_text()
	(_report.get_parent() as ScrollContainer).scroll_vertical = 0
#endregion
