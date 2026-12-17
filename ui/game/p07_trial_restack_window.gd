## P07-T25 trial window ([P07TrialRestack]): "get the dodge back before the attack", free practice.
## Left: the goal (folded; [Hide goal] turns it into free practice), the start line, the events (the first wave, then
## the chosen wave and the attack at 5.1 s), the choice keys (attack now / wait 0.1 s), the first attack of the wait
## wave (cycles paid hit / paid miss / unpaid / call / extra / counter), the step keys (next, all, undo the choice,
## resend the last).
## Right: one receipt per played event with the rhythm and the cooldown left; the samples and the reasons for a missed
## count are shown only after the end; then the verdict, the sum and two levels of hints.
## Bottom: [Sample ▶], [Retry], [Start over], [Back]; the pad's back (ui_cancel) closes and gives the focus back.
class_name P07TrialRestackWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_restack.gd")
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
	"badge": {"zh": "试补层 · 仅演练，不影响真实进度", "en": "Restack trial · practice only, no real progress"},
	"k_goal": {"zh": "目标 ▶", "en": "Goal ▶"},
	"k_goal_open": {"zh": "目标 ▼", "en": "Goal ▼"},
	"k_hide": {"zh": "隐藏目标", "en": "Hide goal"},
	"k_show": {"zh": "显示目标", "en": "Show goal"},
	"k_variant": {"zh": "4.0 秒那一击：%s ▶", "en": "The attack at 4.0 s: %s ▶"},
	"k_next": {"zh": "下一击", "en": "Next"},
	"k_all": {"zh": "一次走完", "en": "Play all"},
	"k_undo": {"zh": "撤销选择", "en": "Undo choice"},
	"k_resend": {"zh": "重发上一笔", "en": "Resend last"},
	"k_sample": {"zh": "样本：%s ▶", "en": "Sample: %s ▶"},
	"k_retry": {"zh": "重试", "en": "Retry"},
	"k_restart": {"zh": "重开", "en": "Start over"},
	"k_close": {"zh": "返回", "en": "Back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_hint2": {"zh": "再提示", "en": "More"},
	"g_events": {"zh": "出手与来袭", "en": "Attacks"},
	"g_plan": {"zh": "下一波", "en": "Next wave"},
	"g_rcpt": {"zh": "回执", "en": "Receipts"},
	"m_no": {"zh": "不行：%s", "en": "Not now: %s"},
	"m_replay": {"zh": "同一笔原样返回，冷却、层数和受伤都没变", "en": "The same receipt back; cooldown, stacks and hurt unchanged"},
}

var trial: P07TrialRestack = null
var message := ""
var goal_open := false
var goal_key: Button = null
var plan_keys: Dictionary = {}
var hide_key: Button = null
var variant_key: Button = null
var retry_key: Button = null
var next_key: Button = null
var all_key: Button = null
var undo_key: Button = null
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


static func open(host: Node, which: String = "base") -> P07TrialRestackWindow:
	if host == null:
		return null
	var w := P07TrialRestackWindow.new()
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
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	close_key = UiTheme.make_stone_button(tx("k_close"), close_window)
	for k in [sample_key, retry_key, restart_key, close_key]:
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


func toggle_hide() -> void:
	trial.toggle_goal()
	_refresh()


func next_variant() -> Dictionary:
	var i := T.VARIANTS.find(trial.variant)
	return _did(trial.set_variant(T.VARIANTS[(i + 1) % T.VARIANTS.size()]))


func next_now() -> Dictionary:
	return _did(trial.step())


func all_now() -> Dictionary:
	return _did(trial.run_all())


func undo_now() -> Dictionary:
	return _did(trial.undo())


func retry() -> void:
	if _closed:
		return
	trial.retry()
	message = ""
	_refresh()
	_focus_first()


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
	for k in [next_key, plan_keys.get(T.ROUTE_WAIT, null), hint_key, restart_key]:
		if k != null and is_instance_valid(k) and not (k as Button).disabled and (k as Button).is_inside_tree():
			(k as Button).grab_focus()
			return
#endregion


#region texts
func receipt_lines() -> Array[String]:
	var out: Array[String] = []
	for r in trial.receipts:
		out.append(T.event_line(r["ev"], lang()) + "：" + T.receipt_line(r, trial.done(), lang()) if lang() == "zh" else T.event_line(r["ev"], lang()) + ": " + T.receipt_line(r, trial.done(), lang()))
	return out


func verdict_lines() -> Array[String]:
	var out: Array[String] = []
	if not trial.done():
		return out
	var v := trial.verdict
	if bool(v["compare"]):
		out.append(T.text("compare", lang()))
	elif not trial.goal_shown:
		out.append(T.text("free", lang()))
	else:
		out.append(T.text("pass" if bool(v["ok"]) else "fail", lang()))
	out.append(T.text("sum", lang()) % [(v["fired"] as Array).size(), int(v["layers"])])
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
	hint_key = null
	var lg := lang()
	title = T.text("title", lg)
	sample_key.text = tx("k_sample") % T.text("s_" + trial.sample, lg)
	var grow := UiTheme.hbox(10)
	_list.add_child(grow)
	goal_key = _key(grow, tx("k_goal_open") if goal_open else tx("k_goal"), toggle_goal, trial.goal_shown, "Goal")
	hide_key = _key(grow, tx("k_hide") if trial.goal_shown else tx("k_show"), toggle_hide, true, "Hide")
	if goal_open and trial.goal_shown:
		_label(_list, T.text("goal", lg), GOLD)
	_label(_list, T.text("start", lg) % [int(trial.state["rat"]), int(D.fresh(T.opts_of(trial.sample))["layers"])])
	_label(_list, tx("g_events"), DIM)
	for i in range(trial.cursor, trial.events.size()):
		_label(_list, T.event_line(trial.events[i], lg), INK)
	_label(_list, tx("g_plan"), DIM)
	var prow := UiTheme.hbox(10)
	_list.add_child(prow)
	for p in [T.ROUTE_NOW, T.ROUTE_WAIT]:
		var b := _key(prow, ("▶ " if trial.route == p else "") + T.text(p, lg), choose.bind(p), trial.sample != "four", "Route_" + p)
		plan_keys[p] = b
	variant_key = _key(_list, tx("k_variant") % T.text("v_" + trial.variant, lg), next_variant, trial.route == T.ROUTE_WAIT and trial.cursor <= trial.first_n(), "Variant")
	var krow := UiTheme.hbox(10)
	_list.add_child(krow)
	var can := trial.route != "" and not trial.done()
	next_key = _key(krow, tx("k_next"), next_now, can, "Next")
	all_key = _key(krow, tx("k_all"), all_now, can, "All")
	var krow2 := UiTheme.hbox(10)
	_list.add_child(krow2)
	undo_key = _key(krow2, tx("k_undo"), undo_now, trial.route != "" and trial.sample != "four", "Undo")
	resend_key = _key(krow2, tx("k_resend"), resend_now, trial.cursor > 0, "Resend")
	if message != "":
		_label(_list, message, WARN)
	_label(_right, tx("g_rcpt"), DIM)
	for line in receipt_lines():
		_label(_right, line)
	if trial.done():
		var vl := verdict_lines()
		var v := trial.verdict
		var judged := not bool(v["compare"]) and trial.goal_shown
		_label(_right, vl[0], (GOOD if bool(v["ok"]) else WARN) if judged else DIM, 22)
		for i in range(1, vl.size()):
			_label(_right, vl[i], GOLD if i >= vl.size() - _hint_count() else INK)
		if judged and not bool(v["ok"]) and trial.hint_level < 2:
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
