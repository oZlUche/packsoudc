## P07-T27 challenge window "the fewest Case the Mark for a 90% second hand" on [P07TrialCasework]. Left: the trial
## and the contrasts, [Try it] and the goal, the target's insight (a pre-fight condition of the sample), the chances,
## then the opening copy (0..3 Case the Mark), the first hand and its pick, the second hand's rate and its confirm,
## other enemies. Right: a refusal on top, the verdict, the steal's own outcome, every hand's receipt, the plain start
## beside this one, the hints. Keys: [Retry], [Hint], [Back]; the pad's back (ui_cancel) closes the window. Neither
## the seed, the things not yet offered nor the next roll is shown. Nothing is saved; no real run is touched.
class_name P07TrialCaseworkWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const ENEMY_KEYS: Array[String] = ["E1", "E2", "E3"]

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 踩点省一份（演练）", "en": "Andreus · one Case the Mark fewer (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 敌人和战前条件是构造的", "en": "Practice only, no real run · no score, reward or discovery · foes and pre-fight state are constructed"},
	"g_sample": {"zh": "题目", "en": "Starts"},
	"g_contrast": {"zh": "对照", "en": "Contrasts"},
	"s_insight": {"zh": "原题", "en": "The trial"},
	"s_plain": {"zh": "目标无洞察", "en": "No insight"},
	"s_r89": {"zh": "另一场 1", "en": "Another fight 1"},
	"s_r90": {"zh": "另一场 2", "en": "Another fight 2"},
	"s_r94": {"zh": "另一场 3", "en": "Another fight 3"},
	"s_r95": {"zh": "另一场 4", "en": "Another fight 4"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"practice": {"zh": "仅演练，不设目标 · 可以随便试", "en": "Practice only, no goal · try anything"},
	"insight_on": {"zh": "目标有洞察（战前条件，战中不能切换）", "en": "The target has insight (a pre-fight condition; it cannot change mid-fight)"},
	"insight_off": {"zh": "目标没有洞察（战前条件，战中不能切换）", "en": "The target has no insight (a pre-fight condition; it cannot change mid-fight)"},
	"chances": {"zh": "随机应变：%d/%d", "en": "Wits: %d/%d"},
	"g_case": {"zh": "1. 开局副本：带几份踩点", "en": "1. Opening copy: how many Case the Mark"},
	"case_n": {"zh": "%d 份", "en": "%d"},
	"case_now": {"zh": "现在：%d 份踩点（只加第二手）", "en": "Now: %d Case the Mark (second hand only)"},
	"case_fixed": {"zh": "已带 %d 份踩点；要改份数请重试", "en": "%d Case the Mark taken; retry to change it"},
	"g_hands": {"zh": "2. 偷取", "en": "2. Steal"},
	"facing": {"zh": "面对：%s", "en": "Facing: %s"},
	"rate": {"zh": "第 %d 手成功率：%d%%", "en": "Hand %d chance: %d%%"},
	"k_steal": {"zh": "偷取（第 %d 手，扣 1）", "en": "Steal (hand %d, costs 1)"},
	"k_confirm": {"zh": "确认偷取（第 %d 手，扣 1）", "en": "Confirm the steal (hand %d, costs 1)"},
	"offer": {"zh": "这一手偷到了，选一件：", "en": "This hand landed; take one:"},
	"k_pick": {"zh": "拿%s", "en": "Take %s"},
	"g_foes": {"zh": "3. 其他敌人", "en": "3. Other foes"},
	"k_face": {"zh": "去%s", "en": "Go to %s"},
	"e_E1": {"zh": "原来的敌人", "en": "the first foe"},
	"e_E2": {"zh": "另一个敌人", "en": "another foe"},
	"e_E3": {"zh": "空手的敌人", "en": "an empty-handed foe"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"g_receipts": {"zh": "每一手（成功率 · 结果 · 扣 · 余量）", "en": "Every hand (chance · outcome · spent · left)"},
	"receipt": {"zh": "%d. %s 第 %d 手 · %d%% · %s · 扣 %d · 余 %d", "en": "%d. %s hand %d · %d%% · %s · spent %d · %d left"},
	"r_hit": {"zh": "偷到", "en": "landed"},
	"r_miss": {"zh": "失手", "en": "missed"},
	"r_took": {"zh": "拿了%s", "en": "took %s"},
	"g_cmp": {"zh": "对照：同一首件，原样不带踩点", "en": "Contrast: the same first thing, no Case the Mark"},
	"cmp": {"zh": "%s：%d 份 · 第二手 %s", "en": "%s: %d copies · second hand %s"},
	"cmp_base": {"zh": "原样", "en": "As it was"},
	"cmp_mine": {"zh": "这次", "en": "This time"},
	"cmp_none": {"zh": "未发生", "en": "did not happen"},
	"cmp_pct": {"zh": "%d%%（%s）", "en": "%d%% (%s)"},
	"h_n": {"zh": "提示 %d/%d：", "en": "Hint %d/%d: "},
	"replay": {"zh": "这一手已经处理过：没有再扣，也没有重掷", "en": "This hand was handled already: nothing charged or rolled again"},
	"why_busy": {"zh": "先选完这一手的东西", "en": "Take this hand's thing first"},
	"why_stale": {"zh": "页面已经变了，按现在的再确认", "en": "The page has changed; confirm what is shown now"},
	"why_left": {"zh": "随机应变不够", "en": "Not enough Wits"},
	"why_empty": {"zh": "它身上没有能拿的了，没有扣", "en": "Nothing to take; nothing spent"},
	"why_missed": {"zh": "这一手失手了，没有东西可选", "en": "This hand missed; nothing to take"},
	"why_picked": {"zh": "这一手已经选过了", "en": "This hand's thing is taken already"},
	"why_phase": {"zh": "先完成上一步", "en": "Finish the step before"},
	"why_write": {"zh": "没有存上，什么也没扣，可以再试", "en": "Not saved; nothing spent; try again"},
}

var state: Dictionary = {}
var goal_open := false
var refused := ""
var note := ""
var hint_level := 0
var sample_keys: Dictionary = {}
## Left keys by name: "case:<n>", "steal", "pick:<key>", "face:<enemy>", "try"
var keys: Dictionary = {}
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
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


static func open(host: Node, at: String = P07TrialCasework.S_INSIGHT) -> P07TrialCaseworkWindow:
	if host == null:
		return null
	var w := P07TrialCaseworkWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(at)
	return w


func start(at: String) -> void:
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
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = P07TrialCasework.fresh(at if at in P07TrialCasework.ORDER else P07TrialCasework.S_INSIGHT)
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := first_key()
	if first != null:
		first.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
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


func phase() -> String:
	return String(state["phase"])


## The first key of the step the trial is at (a pick, the steal, ...)
func first_key() -> Button:
	for k in P07TrialCasework.offer(state):
		var b := keys.get("pick:" + String(k), null) as Button
		if b != null and not b.disabled:
			return b
	for nm in ["steal", "case:%d" % int(state["case"])]:
		var b := keys.get(nm, null) as Button
		if b != null and not b.disabled:
			return b
	return reset_key


#region actions
func _changed() -> void:
	refused = ""
	note = ""
	hint_level = 0
	_refresh()


## Apply an answer: a refusal is shown on top; a refused step that still changed the books (an empty pool found out,
## a failed write cleared) keeps its new state
func _take(r: Dictionary) -> bool:
	state = r["state"]
	note = tx("replay") if bool((r["res"] as Dictionary).get("replay", false)) else ""
	refused = "" if bool(r["ok"]) else why_text(String(r["why"]))
	_refresh()
	return bool(r["ok"])


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialCasework.ORDER or at == sample():
		return
	state = P07TrialCasework.switch(state, at)["state"]
	_changed()
	_anchor = sample_keys.get(at, null)


func set_case(n: int) -> bool:
	if _closed:
		return false
	var r := P07TrialCasework.set_case(state, n)
	if bool(r["ok"]):
		state = r["state"]
		_changed()
		return true
	return _take(r)


func steal() -> bool:
	return not _closed and _take(P07TrialCasework.steal(state))


## The last request once more (what a double press or a late callback sends)
func resend() -> bool:
	return not _closed and _take(P07TrialCasework.resend(state))


## A hand built for the order before the last one (an old page's confirm)
func send_stale() -> bool:
	return not _closed and _take(P07TrialCasework.send_stale(state))


func pick(k: String) -> bool:
	return not _closed and _take(P07TrialCasework.pick(state, k))


func face(which: String) -> bool:
	return not _closed and _take(P07TrialCasework.face(state, which))


## Saved and read back: nothing changes
func read_back() -> void:
	if not _closed:
		_take(P07TrialCasework.read_back(state))


func reset() -> void:
	if _closed:
		return
	state = P07TrialCasework.reset(state)["state"]
	_changed()
	_anchor = reset_key


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = keys.get("try", null)


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialCasework.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialCasework.HINT_MAX:
		return false
	return not P07TrialCasework.hint(state, hint_level + 1, lang()).is_empty()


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
func why_text(why: String) -> String:
	if TEXT.has("why_" + why):
		return tx("why_" + why)
	return P07TrialCasework.text(why, lang())


func item(k: String) -> String:
	return P07TrialCasework.item_name(state, k, lang())


static func foe(which: String) -> String:
	return tx("e_" + which)


func verdict_line() -> String:
	var j := P07TrialCasework.judge(state)
	if not bool(j["goal"]):
		return ""
	if not goal_open and not bool(j["met"]):
		return ""
	return P07TrialCasework.gap_text(state, lang())


func receipt_lines() -> Array[String]:
	var out: Array[String] = []
	var i := 0
	for r in state["receipts"]:
		i += 1
		var line := tx("receipt") % [i, foe(String(r["enemy"])), int(r["hand"]), int(r["pct"]),
			tx("r_hit") if bool(r["hit"]) else tx("r_miss"), int(r["pay"]), int(r["left"])]
		for p in state["picked"]:
			if String(p[0]) == String(r["enemy"]) and int(p[1]) == int(r["hand"]):
				line += " · " + tx("r_took") % item(String(p[2]))
		out.append(line)
	return out


## The plain start beside this one, once the first foe's second hand is settled
func compare_lines() -> Array[String]:
	var out: Array[String] = []
	var c := P07TrialCasework.compare(state)
	var mine: Dictionary = c["chosen"]
	if not bool(mine["done"]):
		return out
	var base: Dictionary = c["plain"]
	out.append(tx("g_cmp"))
	out.append(tx("cmp") % [tx("cmp_base"), 0, tx("cmp_pct") % [int(base["pct"]), tx("r_hit") if bool(base["hit"]) else tx("r_miss")]])
	out.append(tx("cmp") % [tx("cmp_mine"), int(mine["case"]),
		tx("cmp_pct") % [int(mine["pct"]), tx("r_hit") if bool(mine["hit"]) else tx("r_miss")]])
	return out


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for i in range(1, hint_level + 1):
		var h := P07TrialCasework.hint(state, i, lang())
		if h != "":
			out.append(tx("h_n") % [i, P07TrialCasework.HINT_MAX] + h)
	return out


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


func _key(flow: Node, nm: String, text: String, cb: Callable, off: bool = false, on: bool = false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.toggle_mode = on
	b.set_pressed_no_signal(on)
	b.disabled = off or _closed
	b.set_meta("key", nm)
	flow.add_child(b)
	keys[nm] = b
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var mains := _flow(_list, "Samples")
	var others: HFlowContainer = null
	for s in P07TrialCasework.ORDER:
		var at := String(s)
		var main := at == P07TrialCasework.S_INSIGHT
		if not main and others == null:
			_line_in(_list, tx("g_contrast"), 15, DIM)
			others = _flow(_list, "Contrasts")
		sample_keys[at] = _key(mains if main else others, "sample:" + at, tx("s_" + at), pick_sample.bind(at), false, at == sample())
	if P07TrialCasework.has_goal(sample()):
		_key(_flow(_list, "Goal"), "try", tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
		if goal_open:
			_line_in(_list, P07TrialCasework.text("goal", lang()), 16, GOLD)
	else:
		_line_in(_list, P07TrialCasework.text("no_goal", lang()), 15, DIM)
	_line_in(_list, tx("practice"), 14, DIM)
	_line_in(_list, tx("insight_on") if bool(state["insight"]) else tx("insight_off"), 15, INK)
	_line_in(_list, tx("chances") % [int(state["left"]), P07TrialCasework.LEFT], 17, INK)
	_case_group()
	_hand_group()
	_foe_group()


func _case_group() -> void:
	_line_in(_list, tx("g_case"), 17, GOLD)
	var open_up := phase() == P07TrialCasework.P_CONFIG and (state["receipts"] as Array).is_empty()
	var f := _flow(_list, "Case")
	for n in P07TrialCasework.MAX_CASE + 1:
		_key(f, "case:%d" % n, tx("case_n") % n, set_case.bind(n), not open_up, n == int(state["case"]))
	_line_in(_list, (tx("case_now") if open_up else tx("case_fixed")) % int(state["case"]), 15, INK)


func _hand_group() -> void:
	_line_in(_list, tx("g_hands"), 17, GOLD)
	_line_in(_list, tx("facing") % foe(String(state["facing"])), 15, INK)
	var offered := P07TrialCasework.offer(state)
	if not offered.is_empty():
		_line_in(_list, tx("offer"), 15, INK)
		var pf := _flow(_list, "Picks")
		for k in offered:
			_key(pf, "pick:" + String(k), tx("k_pick") % item(String(k)), pick.bind(String(k)))
		return
	var pool := P07TrialCasework.pool_of(state)
	var hand := H.next_hand(pool)
	_line_in(_list, tx("rate") % [hand, P07TrialCasework.quote(state)], 16, INK)
	var label := tx("k_confirm") if hand >= 2 else tx("k_steal")
	_key(_flow(_list, "Hands"), "steal", label % hand, steal, int(state["left"]) < 1)


func _foe_group() -> void:
	_line_in(_list, tx("g_foes"), 17, GOLD)
	var f := _flow(_list, "Foes")
	var busy := not P07TrialCasework.offer(state).is_empty()
	for e in ENEMY_KEYS:
		if e != String(state["facing"]):
			_key(f, "face:" + e, tx("k_face") % foe(e), face.bind(e), busy)


func _refresh_right() -> void:
	_clear(_right)
	if refused != "":
		_line_in(_right, tx("n_refused") % refused, 15, GOLD)
	if note != "":
		_line_in(_right, note, 15, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(P07TrialCasework.judge(state)["met"]) else GOLD)
	var hit := P07TrialCasework.hit_text(state, lang())
	if hit != "":
		_line_in(_right, hit, 15, INK)
	_line_in(_right, tx("g_receipts"), 15, DIM)
	for line in receipt_lines():
		_line_in(_right, line, 14, INK)
	var cmp := compare_lines()
	for k in cmp.size():
		_line_in(_right, cmp[k], 15 if k == 0 else 14, DIM if k == 0 else INK)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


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
	hint_key.disabled = not can_hint()
	var same := find_key(focus_name) if focus_name != "" else null
	if same != null and not same.disabled:
		same.grab_focus()
	elif is_instance_valid(focus) and (not focus.is_inside_tree() or (focus is Button and (focus as Button).disabled)):
		var first := first_key()
		if first != null:
			first.grab_focus()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


func find_key(nm: String) -> Button:
	return keys.get(nm, null) as Button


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
