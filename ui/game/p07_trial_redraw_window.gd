## P07-T31 appraiser window ("放弃初选，换另一件鉴定"). Marked "practice only". Left: the sample (the main start and the
## A2 starts), what is known, the pieces (three bone broadswords of one name told apart by their ids, the chain mail
## that does not fit in the trunk; their affixes now and whether they can be appraised), the chosen piece's slots, what
## a confirm would draw from (no result before it), the keys the appraisal's state allows (appraise; take a result or
## keep the original; after a refusal with 08S3: look at this piece instead, or end), the two items of what is left,
## the same confirm again, save and read back, next chapter, an older copy's callback, and [Try it] for the goal. Nothing
## is ever chosen for the player. Right: the original (A 0 taken at once), the player's acts with the module's receipts,
## which pieces changed, then (goal open) met or what is missing; an A2 sample shows a comparison instead. [Hint] adds
## one level. [Retry], [Undo], [Back].
class_name P07TrialRedrawWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_redraw.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const W := preload("res://ui/game/p07_appraiser_check_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
## The keys below the slots, in their order
const MOVES: Array[String] = ["resend", "save", "chapter", "stale"]

const TEXT := {
	"title": {"zh": "鉴宝师 · 放弃初选，换另一件鉴定（演练）", "en": "Appraiser · give up the first results, appraise another piece (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 不改正式物品", "en": "Practice only · no score or reward · no real item changes"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"sm_main": {"zh": "原题", "en": "Main"},
	"sm_full": {"zh": "三张都有", "en": "All three cards"},
	"sm_no_s3": {"zh": "没有另看一件", "en": "No Another piece"},
	"sm_alone": {"zh": "没有第二件合格", "en": "No second qualified piece"},
	"known": {"zh": "已知：持有%s。三把同名骨柄阔剑甲、乙、丙是三件，编号不同；链甲放不进皮箱。本趟只有一次鉴定。", "en": "Known: holding %s. The three bone broadswords of one name, A, B and C, are three pieces with different ids; the chain mail does not fit in the trunk. One appraisal this trip."},
	"known_full": {"zh": "已知：持有%s、%s、%s；甲 0 按留白类加权并排抽两条。只作对照。", "en": "Known: holding %s, %s and %s; A 0 is drawn side by side with the space category boosted. Compared only."},
	"known_no_s3": {"zh": "已知：没有%s；拒绝后鉴定就结束。只作对照。", "en": "Known: no %s; a refusal ends the appraisal. Compared only."},
	"known_alone": {"zh": "已知：持有%s，但乙、丙取得后加工过，没有第二件合格。只作对照。", "en": "Known: holding %s, but B and C were processed since taken: no second qualified piece. Compared only."},
	"g_pieces": {"zh": "装备（点一件，再点槽位）", "en": "Pieces (pick one, then a slot)"},
	"piece": {"zh": "%s（编号 %s）", "en": "%s · id %s"},
	"piece_line": {"zh": "%s：%s · %s", "en": "%s: %s · %s"},
	"ok_piece": {"zh": "可鉴定", "en": "can be appraised"},
	"no_piece": {"zh": "不可鉴定（%s）", "en": "cannot be appraised (%s)"},
	"g_slots": {"zh": "%s 的槽位", "en": "Slots of %s"},
	"slot": {"zh": "%s 号槽", "en": "Slot %s"},
	"pick_none": {"zh": "还没选装备。", "en": "No piece chosen."},
	"pv_first": {"zh": "确认后在 %s 个候选里抽 %s 条（结果确认后才显示）", "en": "A confirm draws %s from %s options (results show after it)"},
	"pv_other": {"zh": "换这件：在 %s 个候选里按原权重抽 1 条（结果确认后才显示）", "en": "This piece instead: one drawn from %s options by the original weights (shows after it)"},
	"pv_why": {"zh": "不能确认：%s", "en": "Cannot confirm: %s"},
	"k_appraise": {"zh": "鉴定这一槽", "en": "Appraise this slot"},
	"k_take": {"zh": "采用 %s", "en": "Take %s"},
	"k_keep": {"zh": "保留原条", "en": "Keep the original"},
	"k_other": {"zh": "换这件鉴定", "en": "Appraise this one instead"},
	"k_end": {"zh": "结束鉴定", "en": "End the appraisal"},
	"refused_note": {"zh": "已拒绝。只能再看另一件的一个槽，初选全部作废，不能回头。", "en": "Refused. Only one slot of another piece may be looked at; every first result is given up, no way back."},
	"shown_note": {"zh": "结果：%s（原条 %s）", "en": "Results: %s (original %s)"},
	"k_resend": {"zh": "同一次确认再发", "en": "Same confirm again"},
	"k_save": {"zh": "存档并读回", "en": "Save and read back"},
	"k_chapter": {"zh": "进入下一章", "en": "Next chapter"},
	"k_stale": {"zh": "旧副本的回调", "en": "Old copy's callback"},
	"left": {"zh": "本趟鉴定已用：%s · 可换另一件：%s · 第 %s 章", "en": "Appraisal used this trip: %s · another piece possible: %s · chapter %s"},
	"yes": {"zh": "是", "en": "yes"},
	"no": {"zh": "否", "en": "no"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：留下甲的原条，放弃甲的全部初选，改在另一件合格装备上采用一次新结果。不要求抽中哪一条。", "en": "Goal: keep A's own affix, give up every first result of A, and take one new result on another qualified piece instead. Any affix will do."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（甲 0 揭晓后直接采用）：", "en": "Original (A 0 shown and taken at once):"},
	"r_mine": {"zh": "你的鉴定：", "en": "Your appraisal:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"r_changed": {"zh": "改变的装备：%s", "en": "Pieces changed: %s"},
	"r_change": {"zh": "%s 的 %s 号槽 %s → %s", "en": "%s slot %s %s → %s"},
	"l_appraise": {"zh": "鉴定 %s 的 %s 号槽：揭晓 %s", "en": "Appraised %s slot %s: shown %s"},
	"l_take": {"zh": "采用 %s：%s 的 %s 号槽改为 %s", "en": "Took %s: %s slot %s is now %s"},
	"l_keep": {"zh": "保留原条（%s）", "en": "Kept the original (%s)"},
	"l_other": {"zh": "换 %s 的 %s 号槽：作废初选 %s，新结果 %s（按原权重，核对 %s）", "en": "Switched to %s slot %s: gave up %s, new result %s (original weights, check %s)"},
	"l_end": {"zh": "结束鉴定，不换件", "en": "Ended the appraisal, no switch"},
	"l_chapter": {"zh": "进入第 %s 章", "en": "Chapter %s"},
	"l_save": {"zh": "存档并读回：状态照旧", "en": "Saved and read back: the same state"},
	"st_": {"zh": "未用", "en": "unused"},
	"st_shown": {"zh": "待选", "en": "waiting"},
	"st_refused": {"zh": "已拒绝，可换件", "en": "refused, may switch"},
	"st_done": {"zh": "已结束", "en": "ended"},
	"agree": {"zh": "一致", "en": "agrees"},
	"disagree": {"zh": "不一致", "en": "differs"},
	"v_met": {"zh": "达成：甲保持原条，初选全部作废，另一件采用了新结果。", "en": "Met: A kept its own, every first result given up, another piece took the new result."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_first": {"zh": "第一次没有鉴定甲 0", "en": "the first look was not A 0"},
	"g_keep": {"zh": "甲的原条变了", "en": "A's own affix changed"},
	"g_give": {"zh": "没有放弃初选改看另一件", "en": "the first results were not given up for another piece"},
	"g_take": {"zh": "另一件没有采用新结果", "en": "no new result was taken on the other piece"},
	"r_compare": {"zh": "对照（不判题）：原样改了 %s；你的改了 %s。", "en": "Compared (no verdict): the original changed %s; yours changed %s."},
	"r_replay": {"zh": "同一次确认，回到第一次结果，没有再记一次", "en": "The same confirm: the first result again, nothing recorded again"},
	"r_stale": {"zh": "旧副本的回调，不能操作现在这份", "en": "An older copy's callback; it cannot touch this one"},
	"r_no_confirm": {"zh": "还没有确认过", "en": "Nothing confirmed yet"},
	"r_no_pick": {"zh": "先选装备和槽位", "en": "Pick a piece and a slot first"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_compare": {"zh": "这个样本只作对照。", "en": "This sample is compared only."},
	"h_start": {"zh": "先鉴定甲的 0 号槽。", "en": "Start by appraising slot 0 of A."},
	"h_first": {"zh": "停在第一步：第一次要鉴定甲的 0 号槽。", "en": "It stopped at the first step: the first look is slot 0 of A."},
	"h_keep": {"zh": "停在选择结果：采用了甲的初选，甲的原条就没了。", "en": "It stopped at the results: taking A's first result changes A."},
	"h_give": {"zh": "停在拒绝之后：保留原条后还没换另一件看。", "en": "It stopped after the refusal: no other piece was looked at."},
	"h_take": {"zh": "停在第二次结果：另一件的新结果还没采用。", "en": "It stopped at the second result: the other piece's result was not taken."},
	"h_id": {"zh": "「另一件」看编号：同名的骨柄阔剑也是不同的件，只要编号不是甲的就算另一件。", "en": "\"Another piece\" is read by its id: a sword of the same name is another piece as long as its id is not A's."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var act_keys: Dictionary = {}
var move_keys: Dictionary = {}
var try_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _res: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _focus_name := ""


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func sep() -> String:
	return "、" if lang() == "zh" else ", "


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample := T.SM_MAIN, room := Vector2.ZERO) -> P07TrialRedrawWindow:
	if host == null:
		return null
	var w := P07TrialRedrawWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(sample)
	return w


func start(sample: String) -> void:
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
	var badge := Label.new()
	badge.position = Vector2(26, 12)
	badge.size = Vector2(1128, 36)
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(badge, 18, GOLD)
	badge.text = tx("badge")
	bg.add_child(badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [retry_key, undo_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	window_input.connect(_handle)
	trial = T.fresh(sample)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	if _room.x > 0.0:
		available.x = minf(available.x, _room.x)
	if _room.y > 0.0:
		available.y = minf(available.y, _room.y)
	var f := minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)
	if _room != Vector2.ZERO and f < 1.0:
		# a capped room: scale the panel itself (an embedded window's own content scale was seen not to shrink its
		# drawing under xvfb, which then got cut off)
		content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		stone.set_anchors_preset(Control.PRESET_TOP_LEFT)
		stone.size = Vector2(DESIGN)
		stone.scale = Vector2(f, f)
	var px := Vector2i(Vector2(DESIGN) * f)
	popup_centered(px)
	size = px     # headless, an embedded window was seen left at 1 x 1 after a popup


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
## Apply a core op: on a refusal the trial stays and the reason shows. [param focus] names the key to take the
## keyboard after the rebuild ("sample:<s>", "piece:<key>", "slot:<i>", "act:<a>", "move:<m>", "try")
func _apply(r: Dictionary, focus := "") -> bool:
	if _closed:
		return false
	if bool(r["ok"]):
		trial = r["trial"]
		message = ""
	else:
		message = reason(String(r["why"]))
	_focus_name = focus
	_refresh()
	return bool(r["ok"])


func _usable(k: Variant) -> Control:
	var b := k as Button
	return b if b != null and is_instance_valid(b) and not b.disabled else null


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	var found: Control = null
	match parts[0]:
		"sample":
			found = sample_keys.get(parts[1], null)
		"piece":
			found = piece_keys.get(parts[1], null)
		"slot":
			found = slot_keys.get(int(parts[1]), null)
		"act":
			found = _usable(act_keys.get(parts[1], null))
		"move":
			found = _usable(move_keys.get(parts[1], null))
		"try":
			found = try_key
	if found == null and parts[0] != "":
		# the first key the appraisal's state offers, else the first piece
		for k in act_keys.values():
			if _usable(k) != null:
				return k
		found = piece_keys.get(T.FIRST, null)
	return found


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func choose(key: String) -> bool:
	return _apply(T.choose(trial, key), "piece:" + key)


func pick_slot(i: int) -> bool:
	return _apply(T.pick_slot(trial, i), "slot:%d" % i)


func act(a: String) -> bool:
	match a:
		"appraise":
			return _apply(T.appraise(trial), "act:take0")
		"keep":
			return _apply(T.take(trial, -1), "act:other")
		"take0", "take1":
			return _apply(T.take(trial, int(a.substr(4))), "try")
		"other":
			return _apply(T.other(trial), "act:take0")
		"end":
			return _apply(T.end(trial), "try")
	return false


func move(m: String) -> bool:
	match m:
		"resend":
			return _apply(T.resend(trial), "move:resend")
		"save":
			return _apply(T.save(trial), "move:save")
		"chapter":
			return _apply(T.next_chapter(trial), "move:chapter")
		"stale":
			# a callback made for the copy before the last retry or sample switch
			return _apply(T.callback(trial, int(trial["gen"]) - 1, func(t): return T.take(t, 0)), "move:stale")
	return false


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "piece:" + T.FIRST)


func toggle_goal() -> void:
	_apply(T.show_goal(trial, not bool(trial["goal"])), "try")


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_hint = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return String(_res.get("state", "")) != T.ST_MET


func close_window() -> void:
	if _closed:
		return
	_closed = true
	trial = {}
	if on_close.is_valid():
		on_close.call()
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed


func _handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_window()
		set_input_as_handled()
#endregion


#region texts
static func reason(why: String) -> String:
	var key := "r_" + why
	return tx(key) if TEXT.has(key) else W.why_text(why)


static func letter(key: String) -> String:
	match key:
		"sw_a":
			return "A" if lang() == "en" else "甲"
		"sw_b":
			return "B" if lang() == "en" else "乙"
		"sw_c":
			return "C" if lang() == "en" else "丙"
	return ""


static func piece_name(p: Dictionary) -> String:
	var lt := letter(String(p["key"]))
	return tx("piece") % [W.item_name(String(p["id"])) + (" " + lt if lt != "" else ""), str(int(p["uid"]))]


static func affs_text(rows: Array) -> String:
	if rows.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for r in rows:
		parts.append(W.roll_text(r))
	return sep().join(parts)


static func ids_text(ids: Array) -> String:
	if ids.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for a in ids:
		parts.append(W.aff_name(String(a)))
	return sep().join(parts)


static func yn(v: bool) -> String:
	return tx("yes") if v else tx("no")


func result() -> Dictionary:
	return _res


func _piece_by_uid(uid: int) -> Dictionary:
	for p in _res["pieces"]:
		if int((p as Dictionary)["uid"]) == uid:
			return p
	return {}


func _piece_of(key: String) -> Dictionary:
	for p in _res["pieces"]:
		if String((p as Dictionary)["key"]) == key:
			return p
	return {}


func _uid_name(uid: int) -> String:
	var p := _piece_by_uid(uid)
	return piece_name(p) if not p.is_empty() else str(uid)


func row_line(row: Dictionary) -> String:
	match String(row["kind"]):
		"appraise":
			return tx("l_appraise") % [_uid_name(int(row["uid"])), str(int(row["slot"])), affs_text(row["shown"])]
		"take":
			if int(row["k"]) < 0:
				return tx("l_keep") % tx("st_" + String(row["state"]))
			var took: Dictionary = row["took"]
			return tx("l_take") % [W.aff_name(String(took.get("to", ""))), _uid_name(int(took.get("uid", 0))), str(int(took.get("slot", 0))),
				W.aff_name(String(took.get("to", "")))]
		"other":
			return tx("l_other") % [_uid_name(int(row["uid"])), str(int(row["slot"])), affs_text(row["gave_up"]), affs_text(row["shown"]),
				tx("agree") if bool(row.get("agree", false)) else tx("disagree")]
		"end":
			return tx("l_end")
		"chapter":
			return tx("l_chapter") % str(int(_res["ch"]))
		"save":
			return tx("l_save")
	return String(row["kind"])


func changed_text(list: Array) -> String:
	if list.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for c in list:
		var d: Dictionary = c
		var from: Array = d["from"]
		var to: Array = d["to"]
		for i in to.size():
			if i >= from.size() or from[i] != to[i]:
				parts.append(tx("r_change") % [_uid_name(int(d["uid"])), str(i), W.roll_text(from[i]) if i < from.size() else tx("none"), W.roll_text(to[i])])
	return sep().join(parts)


func left_line(lf: Dictionary) -> String:
	return tx("left") % [yn(bool(lf["used"])), yn(bool(lf["other"])), str(int(_res["ch"]))]


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met")
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	return tx("r_compare") % [changed_text(_res["original"]["changed"]), changed_text(_res["changed"])]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		out.append(tx(String(raw[0])))
	return out


func list_text() -> String:
	return _text_of(_list)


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
#endregion


#region layout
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
	b.focus_mode = Control.FOCUS_ALL     # chips here take the keyboard too
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _key(flow: HFlowContainer, text: String, cb: Callable, off := false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.disabled = off
	flow.add_child(b)
	return b


func _known() -> String:
	match String(trial["sample"]):
		T.SM_FULL:
			return tx("known_full") % [W.card_name(R.S1), W.card_name(R.S2), W.card_name(R.S3)]
		T.SM_NO_S3:
			return tx("known_no_s3") % W.card_name(R.S3)
		T.SM_ALONE:
			return tx("known_alone") % W.card_name(R.S3)
	return tx("known") % W.card_name(R.S3)


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	piece_keys.clear()
	slot_keys.clear()
	act_keys.clear()
	move_keys.clear()
	var sample := String(trial["sample"])
	var chosen := String(trial["key"])
	var st := String(_res["state_a"])
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLES:
		var at := k
		sample_keys[at] = _chip(sr, tx("sm_" + at), at == sample, func(): set_sample(at))
	_line_in(_list, _known(), 15, INK)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	var pr := _flow(_list, "Pieces")
	for p in _res["pieces"]:
		var at := String((p as Dictionary)["key"])
		piece_keys[at] = _chip(pr, piece_name(p), at == chosen, func(): choose(at))
	for p in _res["pieces"]:
		var d: Dictionary = p
		var ok := String(d["why"]) == ""
		_line_in(_list, tx("piece_line") % [piece_name(d), affs_text(d["rolls"]), tx("ok_piece") if ok else tx("no_piece") % W.why_text(String(d["why"]))], 14, DIM)
	if chosen == "":
		_line_in(_list, tx("pick_none"), 15, DIM)
	else:
		var cp := _piece_of(chosen)
		_line_in(_list, tx("g_slots") % piece_name(cp), 16, GOLD)
		var sl := _flow(_list, "Slots")
		for i in (cp["rolls"] as Array).size():
			var at := i
			slot_keys[at] = _chip(sl, tx("slot") % str(at), at == int(trial["slot"]), func(): pick_slot(at))
		if int(trial["slot"]) >= 0:
			var pv := T.preview(trial)
			if String(pv["why"]) != "":
				_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
			elif String(pv["kind"]) == "other":
				_line_in(_list, tx("pv_other") % str((pv["rows"] as Array).size()), 15, INK)
			else:
				_line_in(_list, tx("pv_first") % ([str(int(pv["n"])), str((pv["rows"] as Array).size())] if lang() == "en"
					else [str((pv["rows"] as Array).size()), str(int(pv["n"]))]), 15, INK)
	var ar := _flow(_list, "Acts")
	var picked := chosen != "" and int(trial["slot"]) >= 0
	var at_note := _list.get_child_count()
	match st:
		A.ST_SHOWN:
			var cur: Dictionary = A.current({"appraise": _res["record"]})
			_line_in(_list, tx("shown_note") % [affs_text(cur.get("drawn", [])), W.aff_name(String(cur.get("orig", "")))], 15, INK)
			var drawn: Array = cur.get("drawn", [])
			for k in drawn.size():
				var at := "take%d" % k
				act_keys[at] = _key(ar, tx("k_take") % W.roll_text(drawn[k]), func(): act(at))
			act_keys["keep"] = _key(ar, tx("k_keep"), func(): act("keep"))
		A.ST_REFUSED:
			_line_in(_list, tx("refused_note"), 15, GOLD)
			act_keys["other"] = _key(ar, tx("k_other"), func(): act("other"), not picked)
			act_keys["end"] = _key(ar, tx("k_end"), func(): act("end"))
		A.ST_DONE:
			pass
		_:
			act_keys["appraise"] = _key(ar, tx("k_appraise"), func(): act("appraise"), not picked)
	if _list.get_child_count() > at_note:
		_list.move_child(ar, _list.get_child_count() - 1)     # the note above its keys
	var mr := _flow(_list, "Moves")
	for m in MOVES:
		var at := m
		var off := (m == "resend" and int(trial["n"]) == 0) or (m == "stale" and int(trial["gen"]) <= 1)
		move_keys[at] = _key(mr, tx("k_" + at), func(): move(at), off)
	_line_in(_list, left_line(_res["left"]), 15, INK)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tr_row, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["original"]
	_line_in(_right, tx("r_orig"), 16, GOLD)
	_line_in(_right, tx("r_changed") % changed_text(o["changed"]), 15, DIM)
	_line_in(_right, left_line(o["left"]), 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	_line_in(_right, tx("r_changed") % changed_text(_res["changed"]), 15, INK)
	if String(_res["state"]) == T.ST_COMPARE:
		_line_in(_right, compare_line(), 16, GOLD)
	elif bool(trial["goal"]) and String(_res["state"]) in [T.ST_MET, T.ST_NOT_YET]:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty()
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
		return
	_res = T.result(trial)
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_to_hint = false
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_anchor = _msg_label if _msg_label != null else _key_of(_focus_name)
	var f := _key_of(_focus_name)
	if f != null and f.is_inside_tree() and f.focus_mode != Control.FOCUS_NONE:
		f.grab_focus()
	_follow = 6
	set_process(true)


## The key that has the keyboard now (inside this window)
func focused() -> Control:
	return gui_get_focus_owner()


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if _to_hint:
		var rs := _right.get_parent() as ScrollContainer
		rs.scroll_vertical = int(rs.get_v_scroll_bar().max_value)
		if _follow <= 0:
			_to_hint = false
	var sc := _list.get_parent() as ScrollContainer
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
