## P07-T14 challenge window "the last precheck" on [P07TrialAppraiser]: the chapter's last precheck, the appraisal
## kept. Left: the starts and the contrasts, [Try it] and the goal, the facts (chapter, prechecks left, the appraisal,
## Two samples held), the pieces with their slots (press a slot to pick it, again to drop it; a piece's slots only),
## unload / put back, a same-name piece in its place, the next chapter. Right: a refusal on top, the verdict, what is
## picked (legality, cost, what is left: never a category or a count), the last precheck's result (each slot's
## categories and counts, only after confirming), this trial's prechecks, the hints. Keys: [Confirm precheck],
## [Clear selection], [Retry], [Hint], [Back]; the pad's back (ui_cancel) closes the window. Reopening on a kept state
## keeps the record and drops the selection. Nothing is saved outside the window; no appraisal is called.
class_name P07TrialAppraiserWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const CW := preload("res://ui/game/p07_appraiser_check_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0

const TEXT := {
	"title": {"zh": "鉴宝师 · 最后一次预查（演练）", "en": "Appraiser · the last precheck (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 件和已用次数是样本", "en": "Practice only, no real run · no score, reward or discovery · pieces and spent prechecks are samples"},
	"g_sample": {"zh": "题目", "en": "Starts"},
	"g_contrast": {"zh": "对照", "en": "Contrasts"},
	"s_pair": {"zh": "原题", "en": "The trial"},
	"s_swapped": {"zh": "换顺序", "en": "Order swapped"},
	"s_moved": {"zh": "换条件", "en": "Slots swapped"},
	"s_no_p2": {"zh": "没有双样", "en": "No Two samples"},
	"s_empty": {"zh": "无候选的槽", "en": "Slots without options"},
	"s_seen_one": {"zh": "1 号已看一槽", "en": "No.1 seen once"},
	"n_no_p2": {"zh": "对照：没有双样，一次预查只看一个槽；只演练，不设目标", "en": "Contrast: without Two samples a precheck shows one slot; practice only, no goal"},
	"n_seen_one": {"zh": "对照：已花的一次看过 1 号的槽 0；新旧各一仍花一次，只新看一槽；全看过的槽回看不花次数。不设目标", "en": "Contrast: one spent precheck looked at No.1's slot 0; new and old together still cost one and show one new slot; slots all seen are a free look again. No goal"},
	"n_empty": {"zh": "两件骑士板甲：没有合法替代的槽不能查。板甲本来放不进皮箱，不能鉴定；这里只看鉴定状态和资格不变", "en": "Two knight plates: a slot without a legal replacement can't be prechecked. Plates never fit in the trunk, so they can't be appraised anyway; here only the appraisal's state and eligibility staying as they were count"},
	"f_chapter": {"zh": "第 %d 章 · 本章预查用了 %d 次，剩 %d 次（每章 3 次）", "en": "Chapter %d · %d prechecks used this chapter, %d left (3 a chapter)"},
	"f_appraise": {"zh": "本趟鉴定：%s", "en": "This trip's appraisal: %s"},
	"f_p2": {"zh": "持牌 %s：%s", "en": "Card %s: %s"},
	"f_no_p2": {"zh": "未持 %s：一次预查只看一个槽", "en": "%s not held: a precheck shows one slot"},
	"f_spent": {"zh": "本章已查：%s", "en": "Looked at this chapter: %s"},
	"x_spent": {"zh": "%s 槽 %s", "en": "%s slot %s"},
	"g_pieces": {"zh": "本趟搜得的件（点槽选中，再点一下取消；一次只选同一件的槽）", "en": "Pieces found this trip (press a slot to pick it, again to drop it; one piece at a time)"},
	"piece_no": {"zh": "%s %d号", "en": "%s No.%d"},
	"x_gone": {"zh": " · 已卸下", "en": " · unloaded"},
	"slot_chip": {"zh": "槽 %d %s · %s", "en": "Slot %d %s · %s"},
	"st_ok": {"zh": "可查", "en": "open"},
	"st_seen": {"zh": "看过", "en": "seen"},
	"st_fixed": {"zh": "固定", "en": "fixed"},
	"st_slot_empty": {"zh": "无候选", "en": "no options"},
	"k_unload": {"zh": "卸下", "en": "Unload"},
	"k_back_on": {"zh": "放回", "en": "Put back"},
	"k_swap": {"zh": "换一件同名的", "en": "Swap for a same-name piece"},
	"k_next": {"zh": "到下一章（对照）", "en": "Next chapter (contrast)"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：用本章最后一次预查，在同一件上新看两个槽；本趟鉴定留着", "en": "Goal: with this chapter's last precheck, see two new slots on one piece; keep this trip's appraisal"},
	"goal_none": {"zh": "仅演练：这里一次预查新看不到两个槽，不设目标", "en": "Practice only: here no precheck can show two new slots, so there is no goal"},
	"k_confirm": {"zh": "确认预查", "en": "Confirm precheck"},
	"k_cancel": {"zh": "取消选择", "en": "Clear selection"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"why_cross": {"zh": "一次预查只看同一件的槽；要换件，先取消已选的槽", "en": "One precheck looks at one piece; to switch, clear the slots picked first"},
	"why_no_pick": {"zh": "先点一件的槽", "en": "Press a slot of a piece first"},
	"why_stale": {"zh": "选择已经变了，按现在的选择再确认", "en": "The selection has changed; confirm the one shown now"},
	"why_held": {"zh": "已经在身上", "en": "Carried already"},
	"p_none": {"zh": "还没选槽。确认前只显示能不能查、花几次、剩几次", "en": "No slot picked. Before confirming only whether it can go, the cost and what is left are shown"},
	"p_pick": {"zh": "已选：%s · 槽 %s", "en": "Picked: %s · slot %s"},
	"p_cost": {"zh": "新看 %d 个槽，花 1 次（本章剩 %d → %d）", "en": "%d new slot(s), costs 1 (left this chapter %d → %d)"},
	"p_again": {"zh": "这些槽都看过了：回看不花次数，也不算新看", "en": "All these slots were seen: a free look again, nothing new"},
	"p_bad": {"zh": "不能确认：%s", "en": "Can't confirm: %s"},
	"r_head": {"zh": "预查结果 · %s", "en": "Precheck · %s"},
	"r_slot": {"zh": "槽 %d（%s）：数值 %d 条，空间 %d 条", "en": "Slot %d (%s): numeric %d, space %d"},
	"r_cost": {"zh": "花 1 次，本章剩 %d 次", "en": "Cost 1, %d left this chapter"},
	"r_again": {"zh": "回看，不花次数", "en": "A look again, free"},
	"r_repeat": {"zh": "同一次确认已经处理过：没有再扣，也没有再记", "en": "This confirm was handled already: nothing charged or counted again"},
	"g_log": {"zh": "本题的预查", "en": "Prechecks in this trial"},
	"log_line": {"zh": "第 %d 章 · %s 槽 %s%s", "en": "Chapter %d · %s slot %s%s"},
	"log_again": {"zh": "（回看）", "en": " (look again)"},
	"v_met": {"zh": "达标：%s 新看了两个槽，只花一次，本趟鉴定还在", "en": "Met: two new slots seen on %s for one precheck; the appraisal is kept"},
	"v_one": {"zh": "还差一槽：最后一次预查只新看了 %s 的一个槽", "en": "One slot short: the last precheck showed one new slot of %s"},
	"v_untried": {"zh": "还没有用最后一次预查", "en": "The last precheck is not used yet"},
	"v_appraise": {"zh": "本趟鉴定不在原处", "en": "The appraisal is not as it was"},
	"v_practice": {"zh": "仅演练，不设目标 · %s", "en": "Practice only, no goal · %s"},
	"h_n": {"zh": "提示 %d/%d：", "en": "Hint %d/%d: "},
	"h_new": {"zh": "还缺的是新信息：最后一次预查要新看两个槽", "en": "What is missing is new information: the last precheck should show two new slots"},
	"h_one": {"zh": "现在选的只会新看一个槽", "en": "The slots picked now show only one new slot"},
	"h_old": {"zh": "选的槽都看过：回看不花次数，也不算新信息", "en": "The slots picked were all seen: a free look again, no new information"},
	"h_checks": {"zh": "还缺的是次数：本章预查已用完，重试从头再来", "en": "What is missing is a precheck: this chapter's are spent; retry to start over"},
	"h_chapter": {"zh": "本题只算第 1 章的最后一次；重试回到第 1 章", "en": "Only chapter 1's last precheck counts; retry to go back to chapter 1"},
	"h_same_piece": {"zh": "双样一次看两个槽，但两个槽要在同一件上：找一件还有两个能查、没看过的槽", "en": "Two samples shows two slots, but on one piece: look for a piece with two slots that can be checked and were not seen"},
	"h_single": {"zh": "没有双样，一次预查只看一个槽", "en": "Without Two samples a precheck shows one slot"},
	"x_and": {"zh": "、", "en": ", "},
	"x_none": {"zh": "无", "en": "none"},
}

var state: Dictionary = {}
var goal_open := false
## The last confirm's result (P07TrialAppraiser.confirm's res); a refusal keeps it and sets [member refused]
var result: Dictionary = {}
var refused: Dictionary = {}
var hint_level := 0
var sample_keys: Dictionary = {}
## "uid:slot" → the slot's key
var slot_keys: Dictionary = {}
## uid → {"unload": Button, "swap": Button}
var piece_keys: Dictionary = {}
var try_key: Button = null
var next_key: Button = null
var confirm_key: Button = null
var cancel_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
## The request id of the last confirm sent (a second callback with it changes nothing)
var last_req := ""
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _hint_tail: Label = null
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## Open on [param host] at [param at] (a sample of [constant P07TrialAppraiser.ORDER]); [param kept]: a state kept
## from a window closed before (its record stays, its selection does not). Focus goes back on close.
static func open(host: Node, at: String = P07TrialAppraiser.S_PAIR, kept: Dictionary = {}) -> P07TrialAppraiserWindow:
	if host == null:
		return null
	var w := P07TrialAppraiserWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(at, kept)
	return w


func start(at: String, kept: Dictionary = {}) -> void:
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
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 17, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	confirm_key = UiTheme.make_stone_button(tx("k_confirm"), func(): confirm())
	cancel_key = UiTheme.make_stone_button(tx("k_cancel"), clear_pick)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [confirm_key, cancel_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	if not kept.is_empty() and int(kept.get("v", 0)) == P07TrialAppraiser.V:
		state = P07TrialAppraiser.reopen(kept)["state"]
	else:
		state = P07TrialAppraiser.fresh(at if at in P07TrialAppraiser.ORDER else P07TrialAppraiser.S_PAIR)
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := first_slot_key()
	if first != null:
		first.grab_focus()
	else:
		confirm_key.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var row := UiTheme.hbox(0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var gap := Control.new()
	gap.custom_minimum_size.x = PAD     # keeps the last character of a line clear of the scroll bar
	row.add_child(gap)
	return box


static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


func sample() -> String:
	return String(state["sample"])


func first_slot_key() -> Button:
	for u in state["order"]:
		var p := P07TrialAppraiser.piece(state, int(u))
		for i in (p.get("rolls", []) as Array).size():
			var k := slot_keys.get("%d:%d" % [int(u), i], null) as Button
			if k != null:
				return k
	return null


#region actions
## A new sample or a retry: no result, refusal or hint belongs to it
func _changed() -> void:
	result = {}
	refused = {}
	hint_level = 0
	last_req = ""
	_refresh()


## Apply an operation's answer: a refusal is shown on top and changes nothing
func _take(r: Dictionary, what: Dictionary = {}) -> bool:
	if not bool(r["ok"]):
		refused = what.duplicate()
		refused["why"] = String(r["why"])
		_refresh()
		return false
	state = r["state"]
	refused = {}
	_refresh()
	return true


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialAppraiser.ORDER or at == sample():
		return
	state = P07TrialAppraiser.switch(state, at)["state"]
	_changed()
	_anchor = sample_keys.get(at, null)


## A press on a slot: pick it (with its piece) or drop it
func press_slot(uid: int, i: int) -> bool:
	if _closed:
		return false
	var ok := _take(P07TrialAppraiser.toggle_slot(state, uid, i), {"uid": uid, "slot": i})
	_anchor = slot_keys.get("%d:%d" % [uid, i], null)
	return ok


func clear_pick() -> void:
	if _closed:
		return
	_take(P07TrialAppraiser.cancel(state))


## [Confirm precheck]: the request id follows the selection, so a second callback for the same press changes nothing
func confirm(req: String = "") -> Dictionary:
	if _closed:
		return {}
	var id := req if req != "" else "pick-%d" % int(state["ver"])
	var ask := {"id": id}
	if req == "":
		ask["ver"] = int(state["ver"])
	var r := P07TrialAppraiser.confirm(state, ask)
	if not _take(r):
		return {}
	last_req = id
	result = r["res"]
	hint_level = 0
	_refresh()
	return result


func reset() -> void:
	if _closed:
		return
	state = P07TrialAppraiser.reset(state)["state"]
	_changed()
	_anchor = reset_key


func next_chapter() -> void:
	if _closed:
		return
	_take(P07TrialAppraiser.next_chapter(state))
	_anchor = next_key


func unload_or_back(uid: int) -> void:
	if _closed:
		return
	var p := P07TrialAppraiser.piece(state, uid)
	if p.is_empty():
		return
	var r := P07TrialAppraiser.unload(state, uid) if bool(p.get("held", true)) else P07TrialAppraiser.put_back(state, uid)
	_take(r, {"uid": uid})
	_anchor = (piece_keys.get(uid, {}) as Dictionary).get("unload", null)


func swap(uid: int) -> void:
	if _closed:
		return
	var r := P07TrialAppraiser.replace(state, uid)
	if _take(r, {"uid": uid}):
		_anchor = (piece_keys.get(int(r["res"]["uid"]), {}) as Dictionary).get("swap", null)


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialAppraiser.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialAppraiser.HINT_MAX:
		return false
	return not P07TrialAppraiser.hint(state, hint_level + 1).is_empty()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_window()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.is_visible_in_tree():
		_focus_back.grab_focus()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func piece_name(uid: int) -> String:
	var p := R.piece(state["pieces"], uid)
	if p.is_empty():
		return str(uid)
	var nm := CW.item_name(String(p["id"]))
	return tx("piece_no") % [nm, int(p["no"])] if int(p.get("no", 0)) > 0 else nm


func why_text(why: String) -> String:
	if TEXT.has("why_" + why):
		return tx("why_" + why)
	return CW.why_text(why)


func _join(parts: Array) -> String:
	return tx("x_and").join(PackedStringArray(parts)) if not parts.is_empty() else tx("x_none")


func _slots_word(slots: Array) -> String:
	var parts: Array = []
	for i in slots:
		parts.append(str(int(i)))
	return _join(parts)


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var rec: Dictionary = state["rec"]
	var ch := int(rec.get("chapter", 1))
	out.append(tx("f_chapter") % [ch, R.spent(rec, ch), R.left(rec)])
	out.append(tx("f_appraise") % CW.tx("st_" + P07AppraiserCheckAppraise.state(rec)))
	if P07TrialAppraiser.top(state) >= 2:
		out.append(tx("f_p2") % [CW.card_name(R.P2), CW.card_rule(R.P2)])
	else:
		out.append(tx("f_no_p2") % CW.card_name(R.P2))
	var spent: Array = []
	for c in rec.get("checks", []):
		var row: Dictionary = c
		if int(row["ch"]) == ch and not bool(row.get("again", false)):
			spent.append(tx("x_spent") % [piece_name(int(row["uid"])), _slots_word(row["slots"])])
	if not spent.is_empty():
		out.append(tx("f_spent") % _join(spent))
	if TEXT.has("n_" + sample()):
		out.append(tx("n_" + sample()))
	return out


## A slot key's word: open, seen, fixed or no options (the full reason comes with a refusal)
func slot_state(p: Dictionary, i: int) -> String:
	var why := R.slot_why(p, i)
	if why != R.X_OK:
		return tx("st_" + why) if TEXT.has("st_" + why) else CW.why_text(why)
	return tx("st_seen") if R.seen_slots(state["rec"], int(p["uid"])).has(i) else tx("st_ok")


## What is picked: legality, cost, what is left (no category or count before confirming)
func pick_lines() -> Array[String]:
	var out: Array[String] = []
	var pv := P07TrialAppraiser.preview(state)
	if int(pv["uid"]) == 0 or (pv["slots"] as Array).is_empty():
		out.append(tx("p_none"))
		return out
	out.append(tx("p_pick") % [piece_name(int(pv["uid"])), _slots_word(pv["slots"])])
	if String(pv["why"]) != R.X_OK:
		out.append(tx("p_bad") % why_text(String(pv["why"])))
	elif bool(pv["again"]):
		out.append(tx("p_again"))
	else:
		out.append(tx("p_cost") % [(pv["new"] as Array).size(), int(pv["left"]), int(pv["left"]) - 1])
	return out


func result_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var p := R.piece(state["pieces"], int(result["uid"]))
	out.append(tx("r_head") % piece_name(int(result["uid"])))
	for row in result["rows"]:
		var i := int(row["slot"])
		out.append(tx("r_slot") % [i, CW.roll_text(p["rolls"][i]), int(row["view"]["numeric"]), int(row["view"]["space"])])
	out.append(tx("r_again") if bool(result["again"]) else tx("r_cost") % int(result["left"]))
	if bool(result.get("repeat", false)):
		out.append(tx("r_repeat"))
	return out


func log_lines() -> Array[String]:
	var out: Array[String] = []
	var first := (state["start"]["rec"]["checks"] as Array).size()
	var checks: Array = state["rec"]["checks"]
	for k in range(first, checks.size()):
		var row: Dictionary = checks[k]
		out.append(tx("log_line") % [int(row["ch"]), piece_name(int(row["uid"])), _slots_word(row["slots"]),
			tx("log_again") if bool(row.get("again", false)) else ""])
	return out


func verdict_line() -> String:
	if not goal_open:
		return ""
	var j := P07TrialAppraiser.judge(state)
	var line := tx("v_untried")
	if bool(j["met"]):
		line = tx("v_met") % piece_name(int(j["uid"]))
	elif String(j["gap"]) == P07TrialAppraiser.G_ONE:
		line = tx("v_one") % piece_name(int(j["uid"]))
	elif String(j["gap"]) == P07TrialAppraiser.G_APPRAISE:
		line = tx("v_appraise")
	## a contrast with no goal still shows what is missing (Codex T14 A1: practice only, the gap shown, no goal)
	return line if bool(j["goal"]) else tx("v_practice") % line


func refused_line() -> String:
	if refused.is_empty():
		return ""
	return tx("n_refused") % why_text(String(refused["why"]))


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	if hint_level <= 0:
		return out
	var codes := P07TrialAppraiser.hint(state, hint_level)
	for k in codes.size():
		out.append((tx("h_n") % [mini(k + 1, P07TrialAppraiser.HINT_MAX), P07TrialAppraiser.HINT_MAX]) + tx("h_" + codes[k]))
	return out


## Every line on the left / right, in order
func list_text() -> String:
	return _texts(_list)


func report_text() -> String:
	return _texts(_right)


static func _texts(box: Node) -> String:
	var out: PackedStringArray = []
	if box == null:
		return ""
	for c in box.get_children():
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
		elif c is Container:
			var inner := _texts(c)
			if inner != "":
				out.append(inner)
	return "\n".join(out)
#endregion


#region drawing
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


func _flow(box: Node, nm: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	slot_keys.clear()
	piece_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var mains := _flow(_list, "Samples")
	for s in P07TrialAppraiser.MAIN:
		var at := String(s)
		sample_keys[at] = _chip(mains, tx("s_" + at), at == sample(), func(): pick_sample(at))
	_line_in(_list, tx("g_contrast"), 15, DIM)
	var others := _flow(_list, "Contrasts")
	for s in P07TrialAppraiser.ORDER:
		var at := String(s)
		if at in P07TrialAppraiser.MAIN:
			continue
		sample_keys[at] = _chip(others, tx("s_" + at), at == sample(), func(): pick_sample(at))
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal") if sample() in P07TrialAppraiser.GOAL else tx("goal_none"), 16, GOLD)
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	for raw in P07TrialAppraiser.rows(state):
		var row: Dictionary = raw
		var uid := int(row["uid"])
		var p := P07TrialAppraiser.piece(state, uid)
		var held := bool(p.get("held", true))
		_line_in(_list, piece_name(uid) + ("" if held else tx("x_gone")), 16, INK if held else DIM)
		var flow := _flow(_list, "Piece%d" % uid)
		for sl in row["slots"]:
			var i := int(sl["i"])
			var text := tx("slot_chip") % [i, CW.roll_text(p["rolls"][i]), slot_state(p, i)]
			var key := UiTheme.make_stone_button(text, press_slot.bind(uid, i))
			key.toggle_mode = true
			key.set_pressed_no_signal(bool(sl["picked"]))
			flow.add_child(key)
			slot_keys["%d:%d" % [uid, i]] = key
		var acts := _flow(_list, "Acts%d" % uid)
		var keys := {}
		keys["unload"] = UiTheme.make_stone_button(tx("k_unload") if held else tx("k_back_on"), unload_or_back.bind(uid))
		acts.add_child(keys["unload"])
		if int(p.get("no", 0)) > 0 and held:
			keys["swap"] = UiTheme.make_stone_button(tx("k_swap"), swap.bind(uid))
			acts.add_child(keys["swap"])
		piece_keys[uid] = keys
	var more := _flow(_list, "More")
	next_key = UiTheme.make_stone_button(tx("k_next"), next_chapter)
	more.add_child(next_key)


func _refresh_right() -> void:
	_clear(_right)
	var no := refused_line()
	if no != "":
		_line_in(_right, no, 15, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(P07TrialAppraiser.judge(state)["met"]) else GOLD)
	for line in pick_lines():
		_line_in(_right, line, 15, INK)
	var res := result_lines()
	for k in res.size():
		_line_in(_right, res[k], 16 if k == 0 else 15, GOLD if k == 0 else INK)
	var logs := log_lines()
	if not logs.is_empty():
		_line_in(_right, tx("g_log"), 15, DIM)
		for line in logs:
			_line_in(_right, line, 14, DIM)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	if confirm_key == null:
		return
	var pv := P07TrialAppraiser.preview(state)
	confirm_key.disabled = _closed
	cancel_key.disabled = (pv["slots"] as Array).is_empty()
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or _closed:
		return
	var focus := gui_get_focus_owner()
	var focus_name := String(focus.get_meta("key", "")) if is_instance_valid(focus) and focus.has_meta("key") else ""
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	for k in slot_keys:
		(slot_keys[k] as Button).set_meta("key", "slot:" + String(k))
	for u in piece_keys:
		for nm in piece_keys[u]:
			(piece_keys[u][nm] as Button).set_meta("key", "%s:%d" % [nm, int(u)])
	for at in sample_keys:
		(sample_keys[at] as Button).set_meta("key", "sample:" + String(at))
	next_key.set_meta("key", "next")
	try_key.set_meta("key", "try")
	if focus_name != "":
		var again := find_key(focus_name)
		if again != null:
			again.grab_focus()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


## A key on the left by its name ("slot:1401:0", "unload:1401", "swap:1401", "sample:pair", "next", "try")
func find_key(nm: String) -> Button:
	if nm.begins_with("slot:"):
		return slot_keys.get(nm.substr(5), null) as Button
	if nm.begins_with("sample:"):
		return sample_keys.get(nm.substr(7), null) as Button
	if nm == "next":
		return next_key
	if nm == "try":
		return try_key
	var parts := nm.split(":")
	if parts.size() == 2 and parts[1].is_valid_int():
		return (piece_keys.get(int(parts[1]), {}) as Dictionary).get(parts[0], null) as Button
	return null


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if is_instance_valid(_reveal) and _reveal.is_inside_tree():
		scroll_of(_right).ensure_control_visible(_reveal)
	var sc := scroll_of(_list)
	var focus := gui_get_focus_owner()
	if is_instance_valid(focus) and sc.is_ancestor_of(focus):
		sc.ensure_control_visible(focus)
	elif is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
