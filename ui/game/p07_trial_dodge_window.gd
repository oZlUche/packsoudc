## P07-T22 trial window ([P07TrialDodge]): "which two attacks set off the sure dodge", practice only.
## Left: the goal (folded), the start line, the four (or more) incoming attacks with their kind, segments and possible
## loss, each with a guess key (at most two, before the reveal); the plan keys (plain fight / feint); the reveal keys
## (next, all, one back, resend the last).
## Right: the dodge panel line of the chosen plan, one receipt per revealed event (rolls are never shown before), and
## when all is revealed the verdict (or "comparison only"), the sum against the plain fight, the guess check, and two
## levels of hints.
## Bottom: [Sample ▶] cycles the samples, [Start over], [Back]; the pad's back (ui_cancel) closes and gives the focus
## back to what had it before the window opened.
class_name P07TrialDodgeWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_dodge.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const GOOD := Color("9fd27a")

const TEXT := {
	"badge": {"zh": "试闪 · 仅演练，不影响真实进度", "en": "Dodge trial · practice only, no real progress"},
	"k_goal": {"zh": "目标 ▶", "en": "Goal ▶"},
	"k_goal_open": {"zh": "目标 ▼", "en": "Goal ▼"},
	"k_guess": {"zh": "猜它闪过", "en": "Guess dodged"},
	"k_guessed": {"zh": "已猜 ✓", "en": "Guessed ✓"},
	"k_next": {"zh": "下一步", "en": "Next"},
	"k_all": {"zh": "一次走完", "en": "Reveal all"},
	"k_back": {"zh": "退一步", "en": "Step back"},
	"k_resend": {"zh": "重发上一笔", "en": "Resend last"},
	"k_sample": {"zh": "样本：%s ▶", "en": "Sample: %s ▶"},
	"k_restart": {"zh": "重开", "en": "Start over"},
	"k_close": {"zh": "返回", "en": "Back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_hint2": {"zh": "再提示", "en": "More"},
	"g_events": {"zh": "来袭", "en": "Incoming"},
	"g_plan": {"zh": "方案", "en": "Plan"},
	"g_rcpt": {"zh": "回执", "en": "Receipts"},
	"none": {"zh": "（还没揭晓）", "en": "(nothing revealed yet)"},
	"m_no": {"zh": "不行：%s", "en": "Not now: %s"},
	"m_replay": {"zh": "同一笔原样返回，没有再扣或再回", "en": "The same receipt back; nothing taken or given again"},
}

var trial: P07TrialDodge = null
var message := ""
var goal_open := false
var goal_key: Button = null
var plan_keys: Dictionary = {}
var guess_keys: Dictionary = {}
var next_key: Button = null
var all_key: Button = null
var step_back_key: Button = null
var resend_key: Button = null
var hint_key: Button = null
var sample_key: Button = null
var restart_key: Button = null
var close_key: Button = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _return_to: Control = null


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func why_text(why: String) -> String:
	return T.text("x_" + why, lang()) if T.TEXT.has("x_" + why) else why


static func open(host: Node, which: String = "base") -> P07TrialDodgeWindow:
	if host == null:
		return null
	var w := P07TrialDodgeWindow.new()
	w._return_to = host.get_viewport().gui_get_focus_owner() if host.is_inside_tree() else null
	host.add_child(w)
	w.start(which)
	return w


func start(which: String = "base") -> void:
	title = T.text("title", lang())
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
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	var controls := UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	sample_key = UiTheme.make_stone_button("", next_sample)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	close_key = UiTheme.make_stone_button(tx("k_close"), close_window)
	for k in [sample_key, restart_key, close_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	trial = T.open(which)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	_focus_first()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
func _did(step_r: Dictionary) -> Dictionary:
	var res: Dictionary = step_r.get("res", {})
	if bool(res.get("replay", false)):
		message = tx("m_replay")
	elif not bool(step_r.get("ok", false)):
		message = tx("m_no") % why_text(String(step_r.get("why", "")))
	else:
		message = ""
	_refresh()
	return step_r


func toggle_goal() -> void:
	goal_open = not goal_open
	_refresh()


func choose(p: String) -> Dictionary:
	return _did(trial.choose(p))


func guess(n: String) -> Dictionary:
	return _did(trial.toggle_guess(n))


func next_now() -> Dictionary:
	return _did(trial.step())


func all_now() -> Dictionary:
	return _did(trial.run_all())


func back_now() -> Dictionary:
	return _did(trial.back())


func resend_now() -> Dictionary:
	return _did(trial.resend())


func hint_now() -> void:
	trial.next_hint()
	_refresh()


func next_sample() -> void:
	var i := T.SAMPLES.find(trial.sample)
	_did(trial.switch_to(T.SAMPLES[(i + 1) % T.SAMPLES.size()]))


func restart() -> void:
	if _closed:
		return
	trial.restart()
	message = ""
	_refresh()
	_focus_first()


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
	hide()
	if _return_to != null and is_instance_valid(_return_to) and _return_to.is_inside_tree() and _return_to.focus_mode != Control.FOCUS_NONE:
		_return_to.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed


func _focus_first() -> void:
	for k in [next_key, plan_keys.get(T.PLAN_FEINT, null), hint_key, restart_key]:
		if k != null and is_instance_valid(k) and not (k as Button).disabled and (k as Button).is_inside_tree():
			(k as Button).grab_focus()
			return
#endregion


#region texts
func receipt_lines() -> Array[String]:
	var out: Array[String] = []
	for r in trial.receipts:
		out.append(T.receipt_line(r, lang()))
	return out


func verdict_lines() -> Array[String]:
	var out: Array[String] = []
	if not trial.done():
		return out
	var v := trial.verdict
	out.append(T.text("compare", lang()) if bool(v["compare"]) else T.text("pass" if bool(v["ok"]) else "fail", lang()))
	out.append(T.text("sum", lang()) % [int(v["lost"]), int(v["lost_plain"]), int(v["regain"]), int(v["layers"])])
	if not (v["guess"] as Array).is_empty():
		out.append(T.text("guess", lang()) % [int(v["guess_hit"]), (v["guess"] as Array).size()])
	if trial.hint_level >= 1:
		out.append_array(T.hint_lines(v, lang()))
	if trial.hint_level >= 2:
		out.append_array(T.deep_lines(v, lang()))
	return out


func list_text() -> String:
	return "\n".join(_texts(_list))


func report_text() -> String:
	return "\n".join(_texts(_right))


static func _texts(box: Node) -> Array[String]:
	var out: Array[String] = []
	for c in box.get_children():
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
		else:
			out.append_array(_texts(c))
	return out


static func _buttons(box: Node) -> Array[Button]:
	var out: Array[Button] = []
	for c in box.get_children():
		if c is Button:
			out.append(c as Button)
		out.append_array(_buttons(c))
	return out
#endregion


#region view
func _label(box: Node, txt: String, color: Color = INK, sz: int = 17, min_w: float = 530.0) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min_w, 0)
	UiTheme.label(l, sz, color)
	box.add_child(l)
	return l


func _key(box: Node, txt: String, cb: Callable, on: bool = true, nm: String = "") -> Button:
	var b := UiTheme.make_stone_button(txt, cb)
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if nm != "":
		b.name = nm
	box.add_child(b)
	return b


func _refresh() -> void:
	if _closed or _list == null:
		return
	var had := ""
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f != null and (_list.is_ancestor_of(f) or _right.is_ancestor_of(f)):
		had = String(f.name)
	for c in _list.get_children() + _right.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	plan_keys.clear()
	guess_keys.clear()
	hint_key = null
	var lg := lang()
	title = T.text("title", lg)
	sample_key.text = tx("k_sample") % T.text("s_" + trial.sample, lg)
	goal_key = _key(_list, tx("k_goal_open") if goal_open else tx("k_goal"), toggle_goal, true, "Goal")
	if goal_open:
		_label(_list, T.text("goal", lg), GOLD)
	_label(_list, T.text("start", lg) % [int(trial.start["stamina"]), int(trial.start["stamina_max"])])
	_label(_list, tx("g_events"), DIM)
	for ev in trial.events:
		var n := String(ev["name"])
		var row := UiTheme.hbox(8)
		_list.add_child(row)
		_label(row, T.event_line(ev, lg), INK, 17, 330.0)
		var g := _key(row, tx("k_guessed") if n in trial.guess else tx("k_guess"), guess.bind(n), trial.cursor == 0, "Guess" + n)
		guess_keys[n] = g
	_label(_list, tx("g_plan"), DIM)
	var prow := UiTheme.hbox(10)
	_list.add_child(prow)
	for p in [T.PLAN_PLAIN, T.PLAN_FEINT]:
		var b := _key(prow, ("▶ " if trial.plan == p else "") + T.text(p, lg), choose.bind(p), true, "Plan_" + p)
		plan_keys[p] = b
	var krow := UiTheme.hbox(10)
	_list.add_child(krow)
	var can := trial.plan != "" and not trial.done()
	next_key = _key(krow, tx("k_next"), next_now, can, "Next")
	all_key = _key(krow, tx("k_all"), all_now, can, "All")
	var krow2 := UiTheme.hbox(10)
	_list.add_child(krow2)
	step_back_key = _key(krow2, tx("k_back"), back_now, trial.cursor > 0, "Back1")
	resend_key = _key(krow2, tx("k_resend"), resend_now, trial.cursor > 0, "Resend")
	if message != "":
		_label(_list, message, WARN)
	if trial.plan != "":
		_label(_right, D.panel(trial.mine, lg)["line"], GOLD)
	_label(_right, tx("g_rcpt"), DIM)
	var rl := receipt_lines()
	if rl.is_empty():
		_label(_right, tx("none"), DIM)
	for line in rl:
		_label(_right, line)
	if trial.done():
		var vl := verdict_lines()
		var v := trial.verdict
		_label(_right, vl[0], DIM if bool(v["compare"]) else (GOOD if bool(v["ok"]) else WARN), 22)
		for i in range(1, vl.size()):
			_label(_right, vl[i], GOLD if i >= vl.size() - _hint_count() else INK)
		if not bool(v["ok"]) and not bool(v["compare"]) and trial.hint_level < 2:
			hint_key = _key(_right, tx("k_hint") if trial.hint_level == 0 else tx("k_hint2"), hint_now, true, "Hint")
	if had != "":
		for b in _buttons(_list) + _buttons(_right):
			if String(b.name) == had and not b.disabled and b.is_inside_tree():
				b.grab_focus()
				return
		_focus_first()


func _hint_count() -> int:
	var n := 0
	if trial.hint_level >= 1:
		n += T.hint_lines(trial.verdict, lang()).size()
	if trial.hint_level >= 2:
		n += T.deep_lines(trial.verdict, lang()).size()
	return n
#endregion
