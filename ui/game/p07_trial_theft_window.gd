## P07-T19 trial window ([P07TrialTheft]): "take two, leave the salve for after the fight", practice only.
## Left: the goal (folded; unfolded it says only the goal), the chances and this hand, the steal key, the offer (one key
## per item shown), what was taken (each with a drop key), the simulated win.
## Right: before the win only what the player has seen (the hands, their offers and picks); after it the verdict, the
## original batch with where each item went and what it cost, and two levels of hints (the first says what is short,
## the second explains, neither picks for the player).
## Bottom: the samples (E1 / E2 / E3), [Retry] (the whole copy rebuilt), [Back]; the pad's back (ui_cancel) closes.
## Nothing is saved outside the window. Opened by tools/p07/p07_trial_theft.gd and tests.
class_name P07TrialTheftWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_theft.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const GOOD := Color("9fd27a")

const TEXT := {
	"badge": {"zh": "试偷 · 仅演练，不影响真实进度", "en": "Theft trial · practice only, no real progress"},
	"k_goal": {"zh": "目标 ▶", "en": "Goal ▶"},
	"k_goal_open": {"zh": "目标 ▼", "en": "Goal ▼"},
	"left": {"zh": "剩余机会 %d", "en": "Chances left: %d"},
	"k_steal": {"zh": "偷一手", "en": "Steal"},
	"k_win": {"zh": "模拟获胜", "en": "Simulate the win"},
	"k_drop": {"zh": "丢掉", "en": "Drop"},
	"k_retry": {"zh": "重试", "en": "Retry"},
	"k_back": {"zh": "返回", "en": "Back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_hint2": {"zh": "再提示", "en": "More"},
	"sample": {"zh": "样本 %s", "en": "Sample %s"},
	"pick": {"zh": "第 %d 手偷到了，选一件：", "en": "Steal %d landed. Pick one:"},
	"forced": {"zh": "失手了，只能迎战", "en": "Caught: only the fight is left"},
	"g_hands": {"zh": "已偷", "en": "Steals"},
	"g_taken": {"zh": "战前所得", "en": "Taken before the fight"},
	"g_batch": {"zh": "原批次去向", "en": "Where the original loot went"},
	"none": {"zh": "（还没有）", "en": "(none yet)"},
	"hand_hit": {"zh": "第 %d 手：偷到，给了 %s；拿了 %s", "en": "Steal %d: landed, shown %s; took %s"},
	"hand_wait": {"zh": "第 %d 手：偷到，给了 %s；还没选", "en": "Steal %d: landed, shown %s; not picked yet"},
	"hand_miss": {"zh": "第 %d 手：失手", "en": "Steal %d: caught"},
	"m_no": {"zh": "不行：%s", "en": "Not now: %s"},
	"m_replay": {"zh": "还是原来那一手，没有多扣", "en": "The same steal as before; nothing more paid"},
	"x_busy": {"zh": "先选完这一手", "en": "Pick from this steal first"},
}

var trial: P07TrialTheft = null
var message := ""
var goal_open := false
var steal_key: Button = null
var win_key: Button = null
var goal_key: Button = null
var hint_key: Button = null
var offer_keys: Dictionary = {}
var drop_keys: Dictionary = {}
var sample_keys: Dictionary = {}
var retry_key: Button = null
var back_key: Button = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func why_text(why: String) -> String:
	if TEXT.has("x_" + why):
		return tx("x_" + why)
	if T.TEXT.has("x_" + why):
		return T.text("x_" + why, lang())
	return H.text(why, lang())


func key_name(k: String) -> String:
	var e := trial.entry(k)
	if e.is_empty():
		return k
	var d := R.item_def(String(e["id"]))
	return "%s #%d" % [Names.of(d, UiText.lang) if d != null else String(e["id"]), int(e["uid"])]


static func open(host: Node, which: String = "E1") -> P07TrialTheftWindow:
	if host == null:
		return null
	var w := P07TrialTheftWindow.new()
	host.add_child(w)
	w.start(which)
	return w


func start(which: String = "E1") -> void:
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
	for s in T.SAMPLES:
		var k := UiTheme.make_stone_button(tx("sample") % s, switch_to.bind(s))
		sample_keys[s] = k
		controls.add_child(k)
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [retry_key, back_key]:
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
func _did(step: Dictionary) -> Dictionary:
	var res: Dictionary = step.get("res", {})
	if bool(res.get("replay", false)):
		message = tx("m_replay")
	elif not bool(step.get("ok", false)):
		message = tx("m_no") % why_text(String(step.get("why", "")))
	else:
		message = ""
	_refresh()
	return step


func toggle_goal() -> void:
	goal_open = not goal_open
	_refresh()


func steal_now() -> Dictionary:
	return _did(trial.steal())


func pick(k: String) -> Dictionary:
	return _did(trial.pick(k))


func drop(k: String) -> Dictionary:
	return _did(trial.drop(k))


func win_now() -> Dictionary:
	return _did(trial.finish())


func hint_now() -> void:
	trial.next_hint()
	_refresh()


## The whole copy rebuilt under the same conditions; the old verdict and hints are gone
func retry() -> void:
	if _closed:
		return
	trial.retry()
	message = ""
	_refresh()
	_focus_first()


func switch_to(which: String) -> void:
	if _closed:
		return
	_did(trial.switch_to(which))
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
	queue_free()


func is_closed() -> bool:
	return _closed


func _focus_first() -> void:
	for k in [steal_key, win_key, hint_key, retry_key]:
		if k != null and is_instance_valid(k) and not k.disabled and k.is_inside_tree():
			k.grab_focus()
			return
#endregion


#region texts
func status_lines() -> Array[String]:
	var out: Array[String] = [tx("left") % trial.practice.left]
	if trial.forced() and not trial.settled():
		out.append(tx("forced"))
	return out


func hand_lines() -> Array[String]:
	var out: Array[String] = []
	for h in trial.hands():
		var shown := ("、" if lang() == "zh" else ", ").join((h["offer"] as Array).map(func(k): return key_name(String(k))))
		if not bool(h["hit"]):
			out.append(tx("hand_miss") % int(h["hand"]))
		elif String(h["pick"]) == "":
			out.append(tx("hand_wait") % [int(h["hand"]), shown])
		else:
			out.append(tx("hand_hit") % [int(h["hand"]), shown, key_name(String(h["pick"]))])
	return out


func verdict_lines() -> Array[String]:
	var out: Array[String] = []
	if not trial.settled():
		return out
	var v := trial.verdict
	out.append(T.text("pass" if bool(v["ok"]) else "fail", lang()))
	out.append(T.text("sum", lang()) % [int(v["paid"]), int(v["left"]), int(v["kept"]), int(v["dropped"]), int(v["won"])])
	for row in v["rows"]:
		out.append("%s：%s" % [key_name(String(row["key"])), T.row_text(row, lang())] if lang() == "zh" else "%s: %s" % [key_name(String(row["key"])), T.row_text(row, lang())])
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
#endregion


#region view
func _label(box: Node, txt: String, color: Color = INK, sz: int = 17) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(530, 0)
	UiTheme.label(l, sz, color)
	box.add_child(l)
	return l


func _key(box: Node, txt: String, cb: Callable, on: bool = true) -> Button:
	var b := UiTheme.make_stone_button(txt, cb)
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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
	offer_keys.clear()
	drop_keys.clear()
	steal_key = null
	win_key = null
	hint_key = null
	title = T.text("title", lang())
	for s in sample_keys:
		(sample_keys[s] as Button).disabled = s == trial.enemy
	goal_key = _key(_list, tx("k_goal_open") if goal_open else tx("k_goal"), toggle_goal)
	goal_key.name = "Goal"
	if goal_open:
		_label(_list, T.text("goal", lang()), GOLD)
	for line in status_lines():
		_label(_list, line, WARN if line == tx("forced") else INK)
	var open_offer := trial.offer()
	var done := trial.settled()
	steal_key = _key(_list, tx("k_steal"), steal_now, not done and open_offer.is_empty() and not trial.forced())
	steal_key.name = "Steal"
	if not open_offer.is_empty():
		_label(_list, tx("pick") % H.open_hand(trial.pool()), GOLD)
		for k in open_offer:
			var b := _key(_list, key_name(String(k)), pick.bind(String(k)))
			b.name = "Offer%d" % int(trial.entry(String(k))["uid"])
			offer_keys[String(k)] = b
	_label(_list, tx("g_taken"), DIM)
	var kept := trial.kept()
	if kept.is_empty() and trial.dropped().is_empty():
		_label(_list, tx("none"), DIM)
	for k in kept:
		var row := UiTheme.hbox(8)
		_list.add_child(row)
		_label(row, key_name(String(k))).custom_minimum_size = Vector2(300, 0)
		var b := _key(row, tx("k_drop"), drop.bind(String(k)), not done)
		b.name = "Drop%d" % int(trial.entry(String(k))["uid"])
		drop_keys[String(k)] = b
	for k in trial.dropped():
		_label(_list, T.text("d_dropped", lang()) % _hand_of(String(k)) + " · " + key_name(String(k)), DIM)
	win_key = _key(_list, tx("k_win"), win_now, not done and open_offer.is_empty())
	win_key.name = "Win"
	if message != "":
		_label(_list, message, WARN)
	_label(_right, tx("g_hands"), DIM)
	var hl := hand_lines()
	if hl.is_empty():
		_label(_right, tx("none"), DIM)
	for line in hl:
		_label(_right, line)
	if done:
		var vl := verdict_lines()
		_label(_right, vl[0], GOOD if bool(trial.verdict["ok"]) else WARN, 22)
		_label(_right, vl[1])
		_label(_right, tx("g_batch"), DIM)
		for i in range(2, vl.size()):
			_label(_right, vl[i], GOLD if i >= 2 + (trial.verdict["rows"] as Array).size() else INK)
		if not bool(trial.verdict["ok"]) and trial.hint_level < 2:
			hint_key = _key(_right, tx("k_hint") if trial.hint_level == 0 else tx("k_hint2"), hint_now)
			hint_key.name = "Hint"
	if had != "":
		for b in _buttons(_list) + _buttons(_right):
			if String(b.name) == had and not b.disabled and b.is_inside_tree():
				b.grab_focus()
				return
		_focus_first()


static func _buttons(box: Node) -> Array[Button]:
	var out: Array[Button] = []
	for c in box.get_children():
		if c is Button:
			out.append(c as Button)
		out.append_array(_buttons(c))
	return out


func _hand_of(k: String) -> int:
	for t in trial.pool()["taken"]:
		if String((t as Dictionary)["key"]) == k:
			return int((t as Dictionary)["hand"])
	return 0
#endregion
