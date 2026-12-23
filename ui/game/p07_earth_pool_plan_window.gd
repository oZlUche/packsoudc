## P07-1Q practice window: a departure page that keeps ONE earth normal card away for a trip, and the
## trip played batch by batch. Marked "practice only, does not affect a real departure" and "not a deck
## editor". Left (the departure page, nothing drawn, no future candidates shown): the earth normal cards
## that may be kept away (real names; click to choose, again to cancel, another to replace), the
## protected ones with the reason, and three lines: default, draft (for the next departure), in effect
## this trip (copied at departure). Right (the trip): [Depart] copies the sample and the draft; [Next
## batch] deals through the real level module with the trip's card judged batch by batch
## ([P07EarthPoolPlan.verdict]): kept out, paused for this batch (why), not drawable anyway, a pick with
## its own rules, or the plan stopped after leaving the god; the batch's cards are keys (click = take it);
## [Reroll]; [Save and load] round-trips the practice run and its trip (the draft is not re-read). Every
## batch so far is listed. Closing drops everything. Opened by tools/p07/earth_pool_plan.gd and tests only.
## Reason texts reuse [P07EarthPoolDrawWindow] / [P07EarthPoolPreviewWindow].
class_name P07EarthPoolPlanWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 440, 586)
const REPORT_RECT := Rect2(486, 60, 672, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
## Batches listed on the right (newest first); older ones are summed up in one line
const SHOWN := 6

const TEXT := {
	"title": {"zh": "大地 · 出征前暂避一张牌（演练）", "en": "Earth · keep one card away before departing (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 只选暂避，不是完整的卡组编辑", "en": "Practice only, does not affect a real departure · keep-away only, not a deck editor"},
	# left: departure page
	"h_prep": {"zh": "出征准备：这一趟可以暂避的大地普通牌（最多 %d 张。点名字选，再点取消，点另一张替换）",
		"en": "Departure: earth normal cards this trip may keep away (at most %d. Click to choose, again to cancel, another to replace)"},
	"h_guarded": {"zh": "受保护，不能暂避", "en": "Protected, cannot be kept away"},
	"h_not_here": {"zh": "质变牌、质变升级和通用牌不在这里，照原样出现", "en": "Qual cards, upgrades and generic cards are not listed and appear as usual"},
	"l_default": {"zh": "默认：不暂避", "en": "Default: nothing kept away"},
	"l_draft": {"zh": "草稿（下次出发用）：%s", "en": "Draft (for the next departure): %s"},
	"l_draft_none": {"zh": "草稿（下次出发用）：不暂避，和默认一样", "en": "Draft (for the next departure): nothing, same as default"},
	"l_trip": {"zh": "本趟生效：%s（出发时复制）", "en": "In effect this trip: %s (copied at departure)"},
	"l_trip_none": {"zh": "本趟生效：不暂避", "en": "In effect this trip: nothing kept away"},
	"l_no_trip": {"zh": "本趟生效：还没出发", "en": "In effect this trip: not departed yet"},
	"l_differs": {"zh": "草稿改了只影响下次出发，这一趟仍按出发时的", "en": "A changed draft only reaches the next departure; this trip keeps what it departed with"},
	"l_effect": {"zh": "%s的效果：%s", "en": "%s does: %s"},
	"l_notes": {"zh": "没用上：%s", "en": "Not used: %s"},
	"n_unknown": {"zh": "%s牌表里没有（旧档或改了名）", "en": "%s is not in the card table (old save or renamed)"},
	"n_duplicate": {"zh": "%s重复了", "en": "%s is listed twice"},
	"n_over_limit": {"zh": "%s超过这次的上限", "en": "%s is over this trip's limit"},
	"n_not_earth_card": {"zh": "%s不是大地之神的牌", "en": "%s is not an earth card"},
	"n_not_normal": {"zh": "%s是质变牌或升级，不在暂避范围", "en": "%s is a qual card or upgrade, not in range"},
	"n_protected": {"zh": "%s受保护（别的大地牌还要先拿到它）", "en": "%s is protected (another earth card needs it first)"},
	"n_not_earth": {"zh": "%s：这一趟开局奉的不是大地之神，大地的草稿不带过去", "en": "%s: this trip does not start with the earth god; the earth draft stays behind"},
	"n_bad_data": {"zh": "存档里的暂避读不出来，这一趟按默认", "en": "The saved keep-away could not be read; this trip goes on as default"},
	# right: the trip
	"r_none": {"zh": "还没出发：点【出发演练】，从同一份开局复制一局，按出发时的草稿暂避。", "en": "Not departed: Depart copies the same start and keeps away what the draft says at that moment."},
	"r_head": {"zh": "本趟：第 %d 级 · 暂避 %s · 重选还剩 %d 次", "en": "This trip: level %d · keeping away %s · %d rerolls left"},
	"r_nothing": {"zh": "不暂避", "en": "nothing"},
	"r_next": {"zh": "点【下一批】发下一批（不欠选牌时先升一级）。", "en": "Next batch deals the next batch (one level up first when no pick is owed)."},
	"r_take": {"zh": "点一张牌拿下它：", "en": "Click a card to take it:"},
	"b_line": {"zh": "第 %d 批 · 第 %d 级 · %s：%s", "en": "Batch %d · level %d · %s: %s"},
	"b_dealt": {"zh": "发出：%s", "en": "Dealt: %s"},
	"b_reroll": {"zh": "重选：%s → %s（重选 %d → %d 次）", "en": "Rerolled: %s → %s (rerolls %d → %d)"},
	"b_reroll_v": {"zh": "重选时：%s", "en": "On the reroll: %s"},
	"b_took": {"zh": "拿了：%s", "en": "Took: %s"},
	"b_older": {"zh": "更早的 %d 批略去", "en": "%d earlier batches not shown"},
	"k_normal": {"zh": "普通选牌", "en": "normal pick"},
	"k_qual": {"zh": "质变位", "en": "qual slot"},
	"k_generic": {"zh": "质变位（改出通用牌）", "en": "qual slot (generic cards)"},
	"k_select": {"zh": "【甄选】", "en": "Select"},
	"k_seed": {"zh": "【初种】", "en": "seed choice"},
	"k_repick": {"zh": "改信后的重选", "en": "faith-change repick"},
	"k_": {"zh": "不欠选牌", "en": "no pick"},
	"v_default": {"zh": "这一趟不暂避，照原样发牌", "en": "nothing kept away this trip; dealt as usual"},
	"v_applied": {"zh": "暂避%s：这一批不出它，其余照原样", "en": "%s kept away: not in this batch, the rest as usual"},
	"v_miss": {"zh": "%s这一批本来就抽不到（%s），照原样发牌", "en": "%s is not drawable in this batch anyway (%s); dealt as usual"},
	"v_kind": {"zh": "暂避只管普通选牌，%s按它自己的规则来", "en": "keep-away only applies to normal picks; the %s keeps its own rules"},
	"v_paused": {"zh": "这一批暂停暂避%s：%s（只这一批，下一批再看）", "en": "keep-away of %s paused for this batch: %s (this batch only)"},
	"v_left_god": {"zh": "这一趟已经离开大地之神，暂避停到本趟结束，不带进别的神", "en": "this trip left the earth god; keep-away is off for the rest of the trip and never follows another god"},
	"v_dealt": {"zh": "这一批在暂避生效前已经发出，保持原样", "en": "this batch was dealt before; it stays as it is"},
	"v_no_pick": {"zh": "现在不欠选牌", "en": "no pick owed now"},
	# keys
	"depart": {"zh": "出发演练", "en": "Depart"},
	"redepart": {"zh": "重新出发", "en": "Depart again"},
	"next": {"zh": "下一批", "en": "Next batch"},
	"reroll": {"zh": "重选", "en": "Reroll"},
	"reload": {"zh": "存档再读", "en": "Save and load"},
	"restore": {"zh": "恢复默认", "en": "Restore default"},
	"back": {"zh": "返回", "en": "Back"},
	# one-line answers
	"f_chosen": {"zh": "草稿：暂避%s", "en": "Draft: keep away %s"},
	"f_cancel": {"zh": "取消了暂避%s", "en": "No longer keeping away %s"},
	"f_restored": {"zh": "草稿已恢复默认", "en": "Draft back to default"},
	"f_refused": {"zh": "草稿没有改动：%s", "en": "Draft unchanged: %s"},
	"f_departed": {"zh": "出发了：这一趟按%s", "en": "Departed: this trip keeps away %s"},
	"f_pick_first": {"zh": "这一批还摆着，先拿一张", "en": "This batch is still on display; take a card first"},
	"f_no_rerolls": {"zh": "没有重选次数了，这一批没变", "en": "No reroll left; the batch did not change"},
	"f_no_cards": {"zh": "现在没有摆着的牌可以重选", "en": "No batch on display to reroll"},
	"f_own_rules": {"zh": "这一批按自己的规则，不能重选", "en": "This batch keeps its own rules and cannot be rerolled"},
	"f_reloaded": {"zh": "存档再读：这一趟照旧（草稿没有重读）", "en": "Saved and loaded: this trip goes on as it was (the draft was not re-read)"},
	"f_bad_save": {"zh": "存档读不回来，这一趟没变", "en": "The save could not be read back; the trip is unchanged"},
	"f_took": {"zh": "拿了%s", "en": "Took %s"},
}

var plan: P07EarthPoolPlan = null
## Option keys of the departure list: card id -> Button
var option_keys: Dictionary = {}
## Keys of the batch on display, in its order
var card_keys: Array[Button] = []
var depart_key: Button = null
var next_key: Button = null
var reroll_key: Button = null
var reload_key: Button = null
var restore_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
## Last action's one-line answer (cleared by the next action)
var flash := ""
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _head: Label = null
var _pick_row: HFlowContainer = null
var _log: VBoxContainer = null
var _closed := false


static func tx(key: String) -> String:
	if TEXT.has(key):
		return UiText.pick(TEXT[key], key)
	return P07EarthPoolDrawWindow.tx(key)


## Open on [param host] over [param sample] (read only); [param prefs] = {god: [ids]}. null without a sample
static func open(host: Node, sample: RunState, prefs: Dictionary = {}) -> P07EarthPoolPlanWindow:
	if host == null or sample == null:
		return null
	var w := P07EarthPoolPlanWindow.new()
	w.plan = P07EarthPoolPlan.new(sample, prefs)
	host.add_child(w)
	w.start()
	return w


func start() -> void:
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
	var left := ScrollContainer.new()
	left.name = "Departure"
	left.position = LIST_RECT.position
	left.size = LIST_RECT.size
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(left)
	_list = UiTheme.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_list)
	var right := ScrollContainer.new()
	right.name = "Trip"
	right.position = REPORT_RECT.position
	right.size = REPORT_RECT.size
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(right)
	_right = UiTheme.vbox(8)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_right)
	_head = _line_in(_right, "", 18, INK)
	_pick_row = HFlowContainer.new()
	_pick_row.name = "Batch"
	_pick_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_pick_row)
	_log = UiTheme.vbox(6)
	_log.name = "Batches"
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_log)
	controls = UiTheme.hbox(12)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	depart_key = UiTheme.make_stone_button(tx("depart"), depart)
	next_key = UiTheme.make_stone_button(tx("next"), next_batch)
	reroll_key = UiTheme.make_stone_button(tx("reroll"), reroll)
	reload_key = UiTheme.make_stone_button(tx("reload"), save_and_load)
	restore_key = UiTheme.make_stone_button(tx("restore"), restore_default)
	back_key = UiTheme.make_stone_button(tx("back"), close_window)
	for k in [depart_key, next_key, reroll_key, reload_key, restore_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


## The sample's level module (read only; names, effects, rules)
func lv() -> LevelModule:
	return LevelModule.of(plan.source()) if plan != null and plan.source() != null else null


#region actions
## Click a card on the departure list: choose / cancel / replace the draft (never draws)
func choose(cid: StringName) -> Dictionary:
	if _closed:
		return {}
	var was := plan.draft()
	var got := plan.choose(cid)
	if String(got["reason"]) != "":
		flash = tx("f_refused") % note_text({"id": String(cid), "why": got["reason"]})
	elif bool(got.get("cancelled", false)):
		flash = tx("f_cancel") % card_name(was)
	else:
		flash = tx("f_chosen") % card_name(cid)
	_refresh()
	return got


func restore_default() -> void:
	if _closed:
		return
	plan.restore_default()
	flash = tx("f_restored")
	_refresh()


## [Depart] / [Depart again]: a fresh copy of the sample, the trip copied from the draft now
func depart() -> void:
	if _closed:
		return
	plan.depart()
	flash = tx("f_departed") % (card_name(plan.trip.ban) if plan.trip.ban != &"" else tx("r_nothing"))
	_refresh()


func next_batch() -> Dictionary:
	if _closed:
		return {}
	var got := plan.next_batch()
	flash = tx("f_pick_first") if String(got.get("reason", "")) == P07EarthPoolPlan.X_PICK_FIRST else ""
	_refresh()
	return got


## Take card [param i] of the batch on display
func take(i: int) -> StringName:
	if _closed:
		return &""
	var got := plan.choose_card(i)
	flash = tx("f_took") % card_name(got) if got != &"" else ""
	_refresh()
	return got


func reroll() -> Dictionary:
	if _closed:
		return {}
	var got := plan.reroll_batch()
	match String(got.get("reason", "")):
		"":
			flash = ""
		P07EarthPoolPlan.X_NO_REROLLS:
			flash = tx("f_no_rerolls")
		P07EarthPoolPlan.X_OWN_RULES:
			flash = tx("f_own_rules")
		_:
			flash = tx("f_no_cards")
	_refresh()
	return got


## [Save and load]: the practice run through the real save text, the trip next to it; the draft is not read
func save_and_load() -> Dictionary:
	if _closed or plan.run == null:
		return {}
	var got := plan.load_save(plan.save())
	flash = tx("f_reloaded") if String(got["reason"]) == "" else tx("f_bad_save")
	_refresh()
	return got


## Close: the draft, the trip and its copy are dropped
func close_window() -> void:
	if _closed:
		return
	_closed = true
	if plan != null:
		plan.close()
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region text
func card_name(cid: StringName) -> String:
	var def: RunBuffDef = lv().card_def(cid) if lv() != null and cid != &"" else null
	var shown := Names.of(def) if def != null else ""
	return "【%s】" % shown if shown != "" and UiText.lang == "zh" else (shown if shown != "" else String(cid))


func effect_of(cid: StringName) -> String:
	return Glossary.strip_bbcode(lv().card_text(cid)) if lv() != null else ""


func _names(ids: Array) -> String:
	var parts: PackedStringArray = []
	for cid in ids:
		parts.append(card_name(StringName(String(cid))))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


## A preference / restore note ({id, why}) in player words
func note_text(n: Dictionary) -> String:
	var why := String(n.get("why", ""))
	if why == P07EarthPoolPlan.N_BAD:
		return tx("n_bad_data")
	var id := StringName(String(n.get("id", "")))
	var shown := card_name(id) if why != P07EarthPoolPlan.N_UNKNOWN else String(id)
	return tx("n_" + why) % shown if TEXT.has("n_" + why) else shown


## A protection (P_*) or not-drawable ([method EarthPool.why_not]) reason in player words
func why_text(why: String, cid: StringName) -> String:
	var l := plan.practice_level() if plan.run != null else lv()
	match why:
		P07EarthPoolPreview.P_QUAL, P07EarthPoolPreview.P_UPGRADE, P07EarthPoolPreview.P_FORCED, P07EarthPoolPreview.P_REPICK, P07EarthPoolPreview.P_LAST:
			return tx("p_" + why)
		P07EarthPoolPreview.P_PREREQ, P07EarthPoolPlan.S_PREREQ:
			return tx("p_prereq") % _names(_needed(cid))
		P07EarthPoolPreview.P_GUARANTEED:
			return tx("p_guaranteed") % card_name(StringName(String(l.rules().card(cid).get("guaranteed_by", ""))))
		P07EarthPoolPreview.P_SHORT:
			return tx("p_short") % l.rules().choices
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


## Earth cards that still need [param cid] first (in the trip when there is one, else from the table)
func _needed(cid: StringName) -> Array:
	if plan.run != null:
		for row in P07EarthPoolPreview.survey(plan.practice_level())["rows"]:
			if StringName(row["id"]) == cid:
				return row["needed_by"]
	for row in P07EarthPoolPlan.prep_rows(lv().rules()):
		if StringName(row["id"]) == cid:
			return row["needed_by"]
	return []


## A batch verdict in player words
func verdict_text(state: String, reason: String, ban: StringName) -> String:
	match state:
		P07EarthPoolPlan.V_APPLIED:
			return tx("v_applied") % card_name(ban)
		P07EarthPoolPlan.V_MISS:
			return tx("v_miss") % [card_name(ban), why_text(reason, ban)]
		P07EarthPoolPlan.V_KIND:
			return tx("v_kind") % tx("k_" + reason)
		P07EarthPoolPlan.V_PAUSED:
			return tx("v_paused") % [card_name(ban), why_text(reason, ban)]
	return tx("v_" + state)


## Everything the left column says
func list_text() -> String:
	return _text_of(_list)


## Everything the right column says
func report_text() -> String:
	return _text_of(_right)


func _text_of(box: Node) -> String:
	var parts: PackedStringArray = []
	if box == null:
		return ""
	for c in box.get_children():
		if c is Label:
			parts.append((c as Label).text)
		elif c is Button:
			parts.append((c as Button).text)
		else:
			parts.append(_text_of(c))
	return "\n".join(parts)


func _head_text() -> String:
	var lines: Array[String] = []
	if flash != "":
		lines.append(flash)
		lines.append("")
	if plan.run == null:
		lines.append(tx("r_none"))
		return "\n".join(lines)
	var l := plan.practice_level()
	lines.append(tx("r_head") % [l.level(), card_name(plan.trip.ban) if plan.trip.ban != &"" else tx("r_nothing"), l.rerolls_left()])
	if l.offer_ids.is_empty():
		lines.append(tx("r_next"))
	else:
		lines.append(tx("r_take"))
	return "\n".join(lines)


## One batch row of the trip in player words
func batch_text(row: Dictionary) -> String:
	var ban := plan.trip.ban if plan.trip != null else &""
	var lines: Array[String] = [tx("b_line") % [int(row["n"]), int(row["level"]), tx("k_" + String(row["kind"])),
		verdict_text(String(row["state"]), String(row["reason"]), ban)]]
	lines.append("   " + tx("b_dealt") % _names(row["dealt"]))
	for rr in row["rerolls"]:
		var left: Array = rr["left"]
		lines.append("   " + tx("b_reroll") % [_names(rr["before"]), _names(rr["after"]), int(left[0]), int(left[1])])
		if String(rr["state"]) != String(row["state"]):
			lines.append("   " + tx("b_reroll_v") % verdict_text(String(rr["state"]), String(rr["reason"]), ban))
	if String(row["picked"]) != "":
		lines.append("   " + tx("b_took") % card_name(StringName(String(row["picked"]))))
	return "\n".join(lines)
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


func _line_in(box: Node, text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = text
	box.add_child(label)
	return label


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _refresh_list() -> void:
	_clear(_list)
	option_keys.clear()
	var r := lv().rules()
	_line_in(_list, tx("h_prep") % P07EarthPoolPlan.LIMIT, 17, GOLD)
	var flow := HFlowContainer.new()
	flow.name = "Options"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(flow)
	var draft := plan.draft()
	for cid in P07EarthPoolPlan.options(r):
		var id := StringName(cid)
		var b := StoneChip.make(card_name(id), func(): choose(id))
		b.set_pressed_no_signal(draft == id)
		option_keys[id] = b
		flow.add_child(b)
	_line_in(_list, tx("l_default"), 16, INK)
	_line_in(_list, tx("l_draft") % card_name(draft) if draft != &"" else tx("l_draft_none"), 16, GOLD)
	if plan.trip == null:
		_line_in(_list, tx("l_no_trip"), 16, INK)
	else:
		_line_in(_list, tx("l_trip") % card_name(plan.trip.ban) if plan.trip.ban != &"" else tx("l_trip_none"), 16, INK)
		if plan.trip.ban != draft:
			_line_in(_list, tx("l_differs"), 15, DIM)
		if not plan.trip.notes.is_empty():
			var parts: PackedStringArray = []
			for n in plan.trip.notes:
				parts.append(note_text(n))
			_line_in(_list, tx("l_notes") % "；".join(parts) if UiText.lang == "zh" else tx("l_notes") % "; ".join(parts), 15, DIM)
	if draft != &"":
		_line_in(_list, tx("l_effect") % [card_name(draft), effect_of(draft)], 15, DIM)
	_line_in(_list, tx("h_guarded"), 17, GOLD)
	for row in P07EarthPoolPlan.prep_rows(r):
		if String(row["state"]) == P07EarthPoolPlan.PROTECTED:
			var cid := StringName(row["id"])
			_line_in(_list, tx("row") % [card_name(cid), why_text(String(row["reason"]), cid)], 15, DIM)
	_line_in(_list, tx("h_not_here"), 15, DIM)


func _refresh_trip() -> void:
	_clear(_pick_row)
	_clear(_log)
	card_keys.clear()
	if plan.run == null:
		return
	var l := plan.practice_level()
	var ids := l.offer_ids.duplicate()
	for i in ids.size():
		var k := i
		var b := UiTheme.make_stone_button(card_name(StringName(ids[i])), func(): take(k))
		b.tooltip_text = effect_of(StringName(ids[i]))
		card_keys.append(b)
		_pick_row.add_child(b)
	var rows: Array[Dictionary] = plan.trip.batches
	var shown := 0
	for j in range(rows.size() - 1, -1, -1):
		if shown >= SHOWN:
			break
		_line_in(_log, batch_text(rows[j]), 16, GOLD if j == rows.size() - 1 else INK)
		shown += 1
	if rows.size() > SHOWN:
		_line_in(_log, tx("b_older") % (rows.size() - SHOWN), 15, DIM)


func _refresh() -> void:
	if _list == null or plan == null:
		return
	_refresh_list()
	_refresh_trip()
	_head.text = _head_text()
	var on_trip := plan.run != null
	var l := plan.practice_level() if on_trip else null
	depart_key.text = tx("redepart") if on_trip else tx("depart")
	next_key.disabled = not on_trip or not l.offer_ids.is_empty()
	reroll_key.disabled = not on_trip or l.offer_ids.is_empty() or l.rerolls_left() <= 0 or l.seed_offer() or EarthHeavenPerk.select_offer(l)
	reroll_key.text = tx("reroll") + (" (%d)" % l.rerolls_left() if on_trip else "")
	reload_key.disabled = not on_trip
	restore_key.disabled = plan.draft() == &""
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	(_list.get_parent() as ScrollContainer).scroll_vertical = 0
#endregion
