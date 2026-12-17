## P07-T29 appraiser window ("三次预查，让同一次普通搜索遇敌率降 3 个百分点"). Marked "practice only". Left: the sample
## (the main start and the A2 starts), what is known, the pieces (two bone broadswords of one name told apart by their
## ids, the kite shield; the slots a precheck may name and the slots seen this chapter), the chosen piece's slots,
## the cost of the choice (nothing of the result before a confirm), confirm / cancel / the same confirm again / next
## chapter, the chapter and the checks left, which search to look at (k) and [Look at the search risk]; [Try it] opens
## the goal. No precheck is ever chosen for the player. Right: the original (nothing prechecked), the player's prechecks
## with the module's receipts, the pieces counted this chapter, then (once looked) both sides at the same k, the fall in
## points and its share in percent, and (goal open) met or what is missing; an A2 sample shows a comparison instead.
## [Hint] adds one level. [Retry], [Undo], [Back].
class_name P07TrialSearchriskWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_searchrisk.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const W := preload("res://ui/game/p07_appraiser_check_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "鉴宝师 · 三次预查降低搜索遇敌率（演练）", "en": "Appraiser · three prechecks lower the search's encounter chance (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 不抽取遇敌", "en": "Practice only · no score or reward · no encounter is drawn"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"sm_main": {"zh": "原题", "en": "Main"},
	"sm_both": {"zh": "双样 + 行家", "en": "Two samples + Expert"},
	"sm_none": {"zh": "没有行家", "en": "No Expert"},
	"sm_carry": {"zh": "上一章看过 B", "en": "B seen last chapter"},
	"known": {"zh": "已知：第 1 章，持有 %s，本章还剩 3 次预查，还没有预查过。两把同名骨质阔剑是两件，编号不同。", "en": "Known: chapter 1, holding %s, three prechecks left this chapter, none made yet. The two bone broadswords of one name are two pieces with different ids."},
	"known_both": {"zh": "已知：第 1 章，持有 %s 和 %s；双样一次可看同一件的两个槽。只作对照。", "en": "Known: chapter 1, holding %s and %s; Two samples looks at two slots of one piece at once. Compared only."},
	"known_none": {"zh": "已知：第 1 章，没有%s；预查照常，遇敌率不变。只作对照。", "en": "Known: chapter 1, no %s; prechecks work as usual, the chance does not change. Compared only."},
	"known_carry": {"zh": "已知：另一份演练里第 1 章只看过 B 的 0 号槽，现在到了第 2 章，预查恢复为 3 次。只作对照。", "en": "Known: in another copy only slot 0 of B was seen in chapter 1; now chapter 2, three prechecks again. Compared only."},
	"g_pieces": {"zh": "装备（点一件，再点槽位）", "en": "Pieces (pick one, then its slots)"},
	"piece": {"zh": "%s · 编号 %s", "en": "%s · id %s"},
	"piece_line": {"zh": "%s：可预查槽 %s · 本章看过 %s", "en": "%s: slots to precheck %s · seen this chapter %s"},
	"g_slots": {"zh": "%s 的槽位", "en": "Slots of %s"},
	"slot": {"zh": "%s 号槽", "en": "Slot %s"},
	"pick_none": {"zh": "还没选装备。", "en": "No piece chosen."},
	"pv_cost": {"zh": "确认后花 %s 次预查（结果确认后才显示）", "en": "A confirm spends %s precheck (the result shows after it)"},
	"pv_again": {"zh": "再看一次：不花次数，也不算新的一件", "en": "A look again: free, and no new piece"},
	"pv_why": {"zh": "不能确认：%s", "en": "Cannot confirm: %s"},
	"k_confirm": {"zh": "确认预查", "en": "Confirm precheck"},
	"k_cancel": {"zh": "取消选择", "en": "Cancel"},
	"k_resend": {"zh": "同一次确认再发", "en": "Same confirm again"},
	"k_chapter": {"zh": "进入下一章", "en": "Next chapter"},
	"status": {"zh": "第 %s 章 · 本章剩余预查 %s 次 · 持有 %s", "en": "Chapter %s · prechecks left %s · holding %s"},
	"g_k": {"zh": "看哪一次普通搜索", "en": "Which ordinary search"},
	"k_n": {"zh": "第 %s 次", "en": "Search %s"},
	"k_look": {"zh": "看看搜索风险", "en": "Look at the search risk"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：在本章用预查，让同一次普通搜索的遇敌率比原样低 3 个百分点，并看一眼搜索风险。", "en": "Goal: with this chapter's prechecks, make the same ordinary search's encounter chance 3 points lower than the original, and look at the search risk."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（同样的牌，本章没有预查）：", "en": "Original (same cards, no precheck this chapter):"},
	"r_mine": {"zh": "你的预查：", "en": "Your prechecks:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"l_check": {"zh": "%s · %s：%s · 花 %s 次，剩 %s 次 · %s减 %s → %s 个百分点", "en": "%s · %s: %s · spent %s, left %s · %s cut %s → %s"},
	"l_again": {"zh": "%s · %s：%s · 再看一次，不花次数，剩 %s 次", "en": "%s · %s: %s · a look again, free, left %s"},
	"l_chapter": {"zh": "进入第 %s 章：预查恢复为 %s 次，%s清零", "en": "Chapter %s: prechecks back to %s, %s cut reset"},
	"slots": {"zh": "%s 号槽", "en": "slot %s"},
	"r_counted": {"zh": "本章计入的件：%s", "en": "Pieces counted this chapter: %s"},
	"r_unlooked": {"zh": "还没看搜索风险。", "en": "The search risk is not looked at yet."},
	"r_risk_o": {"zh": "原样：第 %s 次普通搜索遇敌 %s", "en": "Original: ordinary search %s, encounter %s"},
	"r_risk_m": {"zh": "现在：第 %s 次普通搜索遇敌 %s", "en": "Now: ordinary search %s, encounter %s"},
	"r_fall": {"zh": "降了 %s 个百分点（相当于原值的 %s）", "en": "Percentage points down: %s (%s of the original)"},
	"v_met": {"zh": "达成：同一次普通搜索遇敌率降了 3 个百分点。", "en": "Met: the same ordinary search's chance is down 3 points."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_look": {"zh": "还没看搜索风险", "en": "the search risk is not looked at"},
	"g_fall": {"zh": "只降了 %s 个百分点，差 %s 个", "en": "percentage points down: %s, short by %s"},
	"r_compare": {"zh": "对照（不判题）：原样 %s；现在 %s；%s。", "en": "Compared (no verdict): original %s; now %s; %s."},
	"r_replay": {"zh": "同一次确认，回到第一次结果，没有再扣次数或再计一件", "en": "The same confirm: the first result again, nothing spent or counted again"},
	"r_old_confirm": {"zh": "上一章的确认，本章不认", "en": "A confirm from an earlier chapter; refused"},
	"r_no_confirm": {"zh": "还没有确认过", "en": "Nothing confirmed yet"},
	"r_no_pick": {"zh": "先选装备和槽位", "en": "Pick a piece and a slot first"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_compare": {"zh": "这个样本只作对照。", "en": "This sample is compared only."},
	"h_short": {"zh": "还差 %s 个百分点；本章还剩 %s 次预查。", "en": "Percentage points still short: %s; prechecks left this chapter: %s."},
	"h_piece": {"zh": "同一章里按「件」计：同一件看几个槽、看几次都只算一件；再看一次不算新的一件。每多一件不同的装备降 1 个百分点，最多 %s 个。", "en": "Within one chapter it counts by piece: however many slots or looks, one piece counts once; a look again is no new piece. Each different piece takes 1 point off, %s at most."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var k_keys: Dictionary = {}
var confirm_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var chapter_key: Button = null
var look_key: Button = null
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
static func open(host: Node, sample := T.SM_MAIN, room := Vector2.ZERO) -> P07TrialSearchriskWindow:
	if host == null:
		return null
	var w := P07TrialSearchriskWindow.new()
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
## keyboard after the rebuild ("sample:<s>", "piece:<key>", "slot:<i>", "k:<k>", "confirm", "cancel", "resend",
## "chapter", "look", "try")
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
		"k":
			found = k_keys.get(int(parts[1]), null)
		"confirm":
			found = _usable(confirm_key)
		"cancel":
			found = _usable(cancel_key)
		"resend":
			found = _usable(resend_key)
		"chapter":
			found = _usable(chapter_key)
		"look":
			found = look_key
		"try":
			found = try_key
	if found == null and parts[0] != "":
		found = piece_keys.get("sw_a", null)
	return found


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func choose(key: String) -> bool:
	return _apply(T.choose(trial, key), "piece:" + key)


func toggle_slot(i: int) -> bool:
	return _apply(T.toggle_slot(trial, i), "slot:%d" % i)


func confirm() -> bool:
	return _apply(T.confirm(trial), "look")


func cancel() -> bool:
	return _apply(T.cancel(trial), "piece:sw_a")


func resend() -> bool:
	return _apply(T.resend(trial), "resend")


func next_chapter() -> bool:
	return _apply(T.next_chapter(trial), "chapter")


func set_k(k: int) -> bool:
	var n := trial.duplicate(true)
	n["k"] = k
	n["looked"] = false
	return _apply({"ok": T.KS.has(k), "why": T.W_BAD, "trial": n}, "k:%d" % k)


func look() -> bool:
	return _apply(T.look(trial, int(trial["k"])), "look")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "piece:sw_a")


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


## A number without a needless ".0"
static func num(v: float) -> String:
	return str(int(round(v))) if absf(v - round(v)) < 0.0001 else ("%.2f" % v).rstrip("0").rstrip(".")


static func pct(v: float) -> String:
	return num(v) + "%"


static func letter(key: String) -> String:
	match key:
		"sw_a":
			return "A"
		"sw_b":
			return "B"
	return ""


static func piece_name(p: Dictionary) -> String:
	var lt := letter(String(p["key"]))
	return tx("piece") % [W.item_name(String(p["id"])) + (" " + lt if lt != "" else ""), str(int(p["uid"]))]


static func slots_text(slots: Array) -> String:
	if slots.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for s in slots:
		parts.append(str(int(s)))
	return ("、" if lang() == "zh" else ", ").join(parts)


static func cards_text(held: Array) -> String:
	if held.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for c in held:
		parts.append(W.card_name(String(c)))
	return sep().join(parts)


func result() -> Dictionary:
	return _res


func _piece_of(key: String) -> Dictionary:
	for p in _res["pieces"]:
		if String((p as Dictionary)["key"]) == key:
			return p
	return {}


func row_line(row: Dictionary) -> String:
	if String(row["kind"]) == "chapter":
		return tx("l_chapter") % [str(int(row["ch"])), str(int(row["left"])), W.card_name(R.P4)]
	var p := _piece_of(String(row["key"]))
	var nm := piece_name(p) if not p.is_empty() else String(row["key"])
	var sl := tx("slots") % slots_text(row["slots"])
	var affs: PackedStringArray = []
	for a in row["aff"]:
		affs.append(W.aff_name(String(a)))
	var seen := sep().join(affs) if not affs.is_empty() else tx("none")
	if bool(row["again"]):
		return tx("l_again") % [nm, sl, seen, str(int(row["left"]))]
	return tx("l_check") % [nm, sl, seen, str(int(row["cost"])), str(int(row["left"])), W.card_name(R.P4),
		str(int(row["cut_from"])), str(int(row["cut_to"]))]


func counted_text() -> String:
	var parts: PackedStringArray = []
	for uid in _res["risk"]["counted"]:
		for p in _res["pieces"]:
			if int((p as Dictionary)["uid"]) == int(uid):
				parts.append(piece_name(p))
	return sep().join(parts) if not parts.is_empty() else tx("none")


func fall_line() -> String:
	var rk: Dictionary = _res["risk"]
	return tx("r_fall") % [num(float(rk["fall"])), pct(float(rk["rel"]))]


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met")
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		if String(g) == T.G_FALL:
			parts.append(tx("g_fall") % [num(float(_res["risk"]["fall"])), num(float(_res["short"]))])
		else:
			parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	var rk: Dictionary = _res["risk"]
	return tx("r_compare") % [pct(float(rk["was"])), pct(float(rk["now"])), fall_line()]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_short":
				out.append(tx(key) % [num(float(a[0])), str(int(a[1]))])
			"h_piece":
				out.append(tx(key) % str(int(a[0])))
			_:
				out.append(tx(key))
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
		T.SM_BOTH:
			return tx("known_both") % [W.card_name(R.P2), W.card_name(R.P4)]
		T.SM_NONE:
			return tx("known_none") % W.card_name(R.P4)
		T.SM_CARRY:
			return tx("known_carry")
	return tx("known") % W.card_name(R.P4)


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	piece_keys.clear()
	slot_keys.clear()
	k_keys.clear()
	var sample := String(trial["sample"])
	var chosen := String(trial["key"])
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
		_line_in(_list, tx("piece_line") % [piece_name(d), slots_text(d["slots"]), slots_text(d["seen_now"])], 14, DIM)
	if chosen == "":
		_line_in(_list, tx("pick_none"), 15, DIM)
	else:
		var cp := _piece_of(chosen)
		_line_in(_list, tx("g_slots") % piece_name(cp), 16, GOLD)
		var sl := _flow(_list, "Slots")
		for i in int(cp["all"]):
			var at := i
			slot_keys[at] = _chip(sl, tx("slot") % str(at), (trial["slots"] as Array).has(at), func(): toggle_slot(at))
		if not (trial["slots"] as Array).is_empty():
			var pv := T.preview(trial)
			if String(pv["why"]) != "":
				_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
			elif bool(pv["again"]):
				_line_in(_list, tx("pv_again"), 15, INK)
			else:
				_line_in(_list, tx("pv_cost") % str(int(pv["cost"])), 15, INK)
	var ar := _flow(_list, "Acts")
	var picked := chosen != "" and not (trial["slots"] as Array).is_empty()
	confirm_key = _key(ar, tx("k_confirm"), confirm, not picked)
	cancel_key = _key(ar, tx("k_cancel"), cancel, chosen == "")
	resend_key = _key(ar, tx("k_resend"), resend, int(trial["n"]) == 0)
	chapter_key = _key(ar, tx("k_chapter"), next_chapter)
	_line_in(_list, tx("status") % [str(int(_res["ch"])), str(int(_res["left"])), cards_text(_res["held"])], 15, INK)
	_line_in(_list, tx("g_k"), 17, GOLD)
	var kr := _flow(_list, "Searches")
	for k in T.KS:
		var at := k
		k_keys[at] = _chip(kr, tx("k_n") % str(at + 1), at == int(trial["k"]), func(): set_k(at))
	look_key = _key(kr, tx("k_look"), look)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tr_row, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var rk: Dictionary = _res["risk"]
	var kn := str(int(trial["k"]) + 1)
	_line_in(_right, tx("r_orig"), 16, GOLD)
	_line_in(_right, tx("r_risk_o") % [kn, pct(float(rk["was"]))], 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	_line_in(_right, tx("r_counted") % counted_text(), 15, INK)
	if not bool(trial["looked"]):
		_line_in(_right, tx("r_unlooked"), 15, DIM)
	else:
		_line_in(_right, tx("r_risk_m") % [kn, pct(float(rk["now"]))], 15, INK)
		_line_in(_right, fall_line(), 15, INK)
	if String(_res["state"]) == T.ST_COMPARE and bool(trial["looked"]):
		_line_in(_right, compare_line(), 16, GOLD)
	elif bool(trial["goal"]) and String(_res["state"]) in [T.ST_MET, T.ST_NOT_YET]:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty() and not bool(trial["looked"])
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
