## MOD-02 bag plan panel on [P07BagPlanPractice] / [P07BagPlan]: the plan is set in the bag, once, and every fight
## resolves it again from what is visible. Left: the faith of this trip, the bag (each weapon instance with
## [Choose] / [Swap for the same] / [Sell]), the Hunt's mark preferences (main and second, in the order pressed),
## [Clear] / [Undo] / [Tidy the bag] / [Save and read back], then the fight: [Meet the foe], this fight's own changes
## (another weapon, another split, off for this fight, take the change back), [Another foe here] and [Start] (one
## confirm). Right: a refusal on top, each ability's plan (what is used and where it came from, or why the original
## rule stays), the fights already started. Keys: [Retry], [Back]; the pad's back (ui_cancel) closes the window.
## Nothing is paid; no real run, fight or save is touched.
class_name P07BagPlanWindow
extends Window

const B := preload("res://core/run/p07/p07_bag_plan.gd")
const R := preload("res://core/run/p07/p07_bag_plan_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const MARKS: Array[String] = ["armor", "regen", "tempo"]

const TEXT := {
	"title": {"zh": "背包预设 · 借明与分标（演练）", "en": "Bag plan · Carry and Split (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不花任何资源 · 三场敌人与背包是构造的", "en": "Practice only, no real run · nothing is spent · the three foes and the bag are constructed"},
	"g_faith": {"zh": "本趟信仰", "en": "This run's faith"},
	"f_sun": {"zh": "日神", "en": "Sun"},
	"f_hunt": {"zh": "狩猎", "en": "Hunt"},
	"g_bag": {"zh": "1. 背包里的武器（借明指定哪一件）", "en": "1. Weapons in the bag (which one receives the light)"},
	"weapon": {"zh": "%s #%d", "en": "%s #%d"},
	"k_choose": {"zh": "指定", "en": "Choose"},
	"k_swap": {"zh": "换同名", "en": "Swap"},
	"k_sell": {"zh": "卖出", "en": "Sell"},
	"chosen": {"zh": "（已指定）", "en": " (chosen)"},
	"g_marks": {"zh": "2. 分标偏好（按按下的先后排序）", "en": "2. Split preferences (in the order pressed)"},
	"mains": {"zh": "主目标", "en": "Main mark"},
	"seconds": {"zh": "副目标", "en": "Second mark"},
	"order": {"zh": "%s %d", "en": "%s %d"},
	"g_tools": {"zh": "3. 方案", "en": "3. The plan"},
	"k_clear": {"zh": "清空", "en": "Clear"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_tidy": {"zh": "整理背包", "en": "Tidy bag"},
	"k_save": {"zh": "存档读回", "en": "Save, reload"},
	"g_fight": {"zh": "4. 遇敌（第 %d/%d 场）", "en": "4. The foe (fight %d/%d)"},
	"g_fight_done": {"zh": "4. 三场都打完了", "en": "4. All three fights are over"},
	"k_meet": {"zh": "遇敌", "en": "Meet the foe"},
	"foe": {"zh": "对手：%s", "en": "Foe: %s"},
	"foe_wolves": {"zh": "饿狼", "en": "Wolves"},
	"foe_golem": {"zh": "石像", "en": "Golem"},
	"foe_shade": {"zh": "暗影", "en": "Shade"},
	"foe_lamp": {"zh": "长明灯", "en": "Ever-lamp"},
	"marks": {"zh": "看得到的本领：%s", "en": "Visible abilities: %s"},
	"g_this": {"zh": "只改这一场（可不改）", "en": "This fight only (optional)"},
	"k_use": {"zh": "本场用%s", "en": "Use %s"},
	"k_split": {"zh": "本场：%s→%s", "en": "Here: %s→%s"},
	"k_off": {"zh": "本场不用", "en": "Not here"},
	"k_back_change": {"zh": "撤回本场改动", "en": "Undo change"},
	"k_alt": {"zh": "这里换个对手", "en": "Another foe here"},
	"k_start": {"zh": "开战", "en": "Start"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"g_plan": {"zh": "现在的方案", "en": "The plan now"},
	"plan": {"zh": "%s · %s：%s", "en": "%s · %s: %s"},
	"g_log": {"zh": "已开战的几场（每场确认 1 次）", "en": "Fights started (1 confirm each)"},
	"log": {"zh": "第 %d 场 %s · %s：%s（%s）", "en": "Fight %d %s · %s: %s (%s)"},
	"why_open": {"zh": "先把这一场打完", "en": "Finish this fight first"},
	"why_closed": {"zh": "还没遇敌", "en": "No foe yet"},
	"why_done": {"zh": "三场都打完了", "en": "All three fights are over"},
	"why_nothing": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"why_uid": {"zh": "背包里没有这一件", "en": "Not in the bag"},
}

var state: Dictionary = {}
var refused := ""
## Left keys by name: "faith:<f>", "choose:<uid>", "swap:<uid>", "sell:<uid>", "main:<m>", "second:<m>", "clear",
## "undo", "tidy", "save", "meet", "use:<uid>", "split:<main>:<second>", "off:<ability>", "back_change", "alt", "start"
var keys: Dictionary = {}
var reset_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _keep_left := 0


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node, at_faith: String = R.SUN) -> P07BagPlanWindow:
	if host == null:
		return null
	var w := P07BagPlanWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(at_faith)
	return w


func start(at_faith: String) -> void:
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
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [reset_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = R.fresh(at_faith)
	_refresh()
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


func first_key() -> Button:
	for nm in ["start", "meet"]:
		var b := keys.get(nm, null) as Button
		if b != null and not b.disabled:
			return b
	return reset_key


#region actions
func _take(r: Dictionary) -> bool:
	state = r["state"]
	refused = "" if bool(r["ok"]) else tx("why_" + String(r["why"]))
	_refresh()
	return bool(r["ok"])


func faith(f: String) -> bool:
	return not _closed and _take(R.change_faith(state, f))


func choose(uid: int) -> bool:
	var now := int((state["intents"][B.SUN] as Dictionary).get("uid", 0))
	return not _closed and _take(R.want_sun(state, 0 if now == uid else uid))


func swap(uid: int) -> bool:
	return not _closed and _take(R.swap_same(state, uid))


func sell(uid: int) -> bool:
	return not _closed and _take(R.sell(state, uid))


func mark(m: String, second: bool) -> bool:
	return not _closed and _take(R.toggle_mark(state, m, second))


func clear() -> bool:
	return not _closed and _take(R.clear(state))


func undo() -> bool:
	return not _closed and _take(R.undo(state))


func tidy() -> bool:
	return not _closed and _take(R.reorder(state))


func save_load() -> bool:
	return not _closed and _take(R.read_back(state))


## Meet the foe: the focus goes to [Start], so the fight is one confirm away
func meet() -> bool:
	if _closed or not _take(R.meet(state)):
		return false
	var k := find_key("start")
	if k != null:
		k.grab_focus()
	return true


func change(ability: String, choice: Dictionary) -> bool:
	return not _closed and _take(R.override(state, ability, choice))


func other_foe() -> bool:
	return not _closed and _take(R.other_foe(state))


func begin_fight() -> bool:
	return not _closed and _take(R.start(state))


func reset() -> void:
	if _closed:
		return
	state = R.reset(state)["state"]
	refused = ""
	_refresh()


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
static func weapon_name(w: Dictionary) -> String:
	var d := load("res://data/items/%s.tres" % String(w["id"])) as ItemDef if ResourceLoader.exists("res://data/items/%s.tres" % String(w["id"])) else null
	var nm := Names.of(d, lang()) if d != null else String(w["name"])
	return tx("weapon") % [nm, int(w["uid"]) - R.UID_FIRST]


func weapon_of(uid: int) -> Dictionary:
	for w in state["weapons"]:
		if int(w["uid"]) == uid:
			return w
	return {}


static func mark_text(m: String) -> String:
	return B.mark_name(m)


func ability_name(a: String) -> String:
	return B.text(a, lang())


## A resolved row's text: the weapon by its numbered name (the same-named ones apart)
func row_text(row: Dictionary) -> String:
	if bool(row["use"]) and String(row["ability"]) == B.SUN:
		var w := weapon_of(int(row["value"]["uid"]))
		return B.text("use_sun", lang()) % (weapon_name(w) if not w.is_empty() else String(row["value"]["name"]))
	return B.line(row, lang())


func plan_lines() -> Array[String]:
	var out: Array[String] = []
	for row in R.resolved(state):
		out.append(tx("plan") % [ability_name(String(row["ability"])), B.text(String(row["source"]), lang()), row_text(row)])
	return out


func log_lines() -> Array[String]:
	var out: Array[String] = []
	var i := 0
	for e in state["log"]:
		i += 1
		var row := B.row_of(e["rows"], String(e["faith"]))
		out.append(tx("log") % [i, tx("foe_" + String(e["foe"])), ability_name(String(e["faith"])), row_text(row),
			B.text(String(row["source"]), lang())])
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
	keys.clear()
	var fight_open := bool(state["open"])
	_line_in(_list, tx("g_faith"), 17, GOLD)
	var ff := _flow(_list, "Faith")
	for f in [R.SUN, R.HUNT]:
		_key(ff, "faith:" + f, tx("f_" + f), faith.bind(f), false, String(state["faith"]) == f)
	_line_in(_list, tx("g_bag"), 17, GOLD)
	var chosen := int((state["intents"][B.SUN] as Dictionary).get("uid", 0))
	for w in state["weapons"]:
		var uid := int(w["uid"])
		_line_in(_list, weapon_name(w) + (tx("chosen") if uid == chosen else ""), 15, INK)
		var wf := _flow(_list, "W%d" % uid)
		_key(wf, "choose:%d" % uid, tx("k_choose"), choose.bind(uid), false, uid == chosen)
		_key(wf, "swap:%d" % uid, tx("k_swap"), swap.bind(uid))
		_key(wf, "sell:%d" % uid, tx("k_sell"), sell.bind(uid))
	_line_in(_list, tx("g_marks"), 17, GOLD)
	var h: Dictionary = state["intents"][B.HUNT]
	for second in [false, true]:
		var list: Array = h.get("seconds" if second else "mains", [])
		_line_in(_list, tx("seconds" if second else "mains"), 15, INK)
		var mf := _flow(_list, "Seconds" if second else "Mains")
		for m in MARKS:
			var at := list.find(m)
			var label := tx("order") % [mark_text(m), at + 1] if at >= 0 else mark_text(m)
			_key(mf, ("second:" if second else "main:") + m, label, mark.bind(m, second), false, at >= 0)
	_line_in(_list, tx("g_tools"), 17, GOLD)
	var tf := _flow(_list, "Tools")
	_key(tf, "clear", tx("k_clear"), clear)
	_key(tf, "undo", tx("k_undo"), undo, (state["undo"] as Array).is_empty())
	_key(tf, "tidy", tx("k_tidy"), tidy)
	_key(tf, "save", tx("k_save"), save_load)
	_fight_group(fight_open)


func _fight_group(fight_open: bool) -> void:
	var at := int(state["at"])
	if at >= R.FIGHTS.size():
		_line_in(_list, tx("g_fight_done"), 17, GOLD)
		return
	_line_in(_list, tx("g_fight") % [at + 1, R.FIGHTS.size()], 17, GOLD)
	if not fight_open:
		_key(_flow(_list, "Meet"), "meet", tx("k_meet"), meet)
		return
	var f := R.fight_of(state)
	_line_in(_list, tx("foe") % tx("foe_" + String(f["foe"])), 15, INK)
	var seen: PackedStringArray = []
	for m in f["mains"]:
		seen.append(mark_text(String(m)))
	_line_in(_list, tx("marks") % ("、" if lang() == "zh" else ", ").join(seen), 15, INK)
	_line_in(_list, tx("g_this"), 15, DIM)
	var of := _flow(_list, "This")
	var a := String(state["faith"])
	if a == R.SUN:
		for w in state["weapons"]:
			_key(of, "use:%d" % int(w["uid"]), tx("k_use") % weapon_name(w), change.bind(R.SUN, {"uid": int(w["uid"])}))
	else:
		var opts: Dictionary = R.facts(state)[R.HUNT]["options"]
		for m in f["mains"]:
			for s2 in opts.get(String(m), []):
				_key(of, "split:%s:%s" % [m, s2], tx("k_split") % [mark_text(String(m)), mark_text(String(s2))],
					change.bind(R.HUNT, {"main": String(m), "second": String(s2)}))
	_key(of, "off:" + a, tx("k_off"), change.bind(a, {"off": true}))
	_key(of, "back_change", tx("k_back_change"), change.bind(a, {}), not (state["override"] as Dictionary).has(a))
	var sf := _flow(_list, "Start")
	if int(f["node"]) == int(R.ALT["node"]):
		_key(sf, "alt", tx("k_alt"), other_foe)
	_key(sf, "start", tx("k_start"), begin_fight)


func _refresh_right() -> void:
	_clear(_right)
	if refused != "":
		_line_in(_right, tx("n_refused") % refused, 15, GOLD)
	_line_in(_right, tx("g_plan"), 15, DIM)
	for row in R.resolved(state):
		var line := tx("plan") % [ability_name(String(row["ability"])), B.text(String(row["source"]), lang()), row_text(row)]
		_line_in(_right, line, 15, GOOD if bool(row["use"]) else INK)
	var logs := log_lines()
	if not logs.is_empty():
		_line_in(_right, tx("g_log"), 15, DIM)
		for line in logs:
			_line_in(_right, line, 14, INK)


func _refresh() -> void:
	if _list == null or _closed:
		return
	var focus := gui_get_focus_owner()
	var focus_name := String(focus.get_meta("key", "")) if is_instance_valid(focus) and focus.has_meta("key") else ""
	_keep_left = scroll_of(_list).scroll_vertical
	_refresh_list()
	_refresh_right()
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
	var sc := scroll_of(_list)
	var focus := gui_get_focus_owner()
	if is_instance_valid(focus) and sc.is_ancestor_of(focus):
		sc.ensure_control_visible(focus)
	else:
		sc.scroll_vertical = _keep_left
#endregion
