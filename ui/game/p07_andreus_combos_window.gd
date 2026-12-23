## P07-L2-17 Andreus' ten character cards, three trips (practice window): pick a trip (at most five cards each, taken at
## the normal slots), walk the sample map, peek, act on the page before the fight, steal and pick, vanish, fight the
## fixed sample of attacks (dodges and Head Start; win or lose is the operator's call), pay the ransom.
## Left: the trips (1/2/3, lucky or unlucky rolls, start with no Wits), the keys for this step (greyed ones keep their
## reason on the right), the checks (same request again, the map comparison, the ID list).
## Right: the trip's lines (wallet, scouting, page, fight, ransom, outcome), each fight event (for L1-18), the map
## comparison or the ID list when asked, the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) closes the window. Nothing is saved outside the window.
## Opened by tools/p07/p07_andreus_combos.gd and tests.
class_name P07AndreusCombosWindow
extends Window

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const TR := preload("res://core/run/faith/p07_andreus_combos_trip.gd")
const PR := preload("res://core/run/faith/p07_andreus_combos_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const HIST_MAX := 14

const TEXT := {
	"title": {"zh": "安德烈乌斯十张专属牌 · 三趟对照（演练）", "en": "Andreus' ten cards · three trips (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 地图、敌人、来袭、取样和估价都是样本", "en": "Practice only, no real run · map, foe, attacks, rolls and values are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_trip": {"zh": "选一趟", "en": "Pick a trip"},
	"k_trip": {"zh": "第 %d 趟", "en": "Trip %d"},
	"k_lucky": {"zh": "取样偏好", "en": "Lucky rolls"},
	"k_zero": {"zh": "开局 0 次随机应变", "en": "Start with no Wits"},
	"g_step": {"zh": "这一步", "en": "This step"},
	"g_check": {"zh": "核对", "en": "Checks"},
	"k_same": {"zh": "同一请求再发", "en": "Same request again"},
	"k_map": {"zh": "地图对照", "en": "Map comparison"},
	"k_ids": {"zh": "牌号清单", "en": "Card ID list"},
	"g_lines": {"zh": "这一趟", "en": "This trip"},
	"g_events": {"zh": "逐次来袭与出手（样本，给 L1-18）", "en": "Each attack (sample, for L1-18)"},
	"ev_foe": {"zh": "%s · %s · %d 段 · %s · 层 %d→%d · 掉血 %d", "en": "%s · %s · %d hit(s) · %s · stacks %d→%d · lost %d"},
	"ev_me": {"zh": "%s · %s · %s · 层 %d→%d · 额外 ＋%d", "en": "%s · %s · %s · stacks %d→%d · extra +%d"},
	"ev_loss": {"zh": "%s · %s · 持续伤害 %d（不判定）", "en": "%s · %s · damage over time %d (not judged)"},
	"ev_same": {"zh": "（同秒）", "en": " (same second)"},
	"hit": {"zh": "命中", "en": "hit"},
	"miss": {"zh": "落空", "en": "missed"},
	"g_map": {"zh": "地图对照：首次接敌前的暗记与探头", "en": "Map comparison: Marks and Peek before first contact"},
	"map_line": {"zh": "%s：暗记 %d · %s", "en": "%s: Marks %d · %s"},
	"can_peek": {"zh": "可探头", "en": "can peek"},
	"no_peek": {"zh": "不能探头", "en": "no peek"},
	"aeb": {"zh": "A—E—B：%s → 暗记 %d · 步数 %d · 探头 %d%s", "en": "A—E—B: %s → Marks %d · steps %d · peek %d%s"},
	"aeb_no": {"zh": "（%s）", "en": " (%s)"},
	"row": {"zh": "%s：多耗 %d · 洞察 %d · 余血 %d · 首动 %s%s", "en": "%s: +%d · insight %d · %d Health left · first strike %s%s"},
	"g_ids": {"zh": "应测 10 个 · 实测 %d 个 · 差 %s", "en": "Should test 10 · tested %d · missing %s"},
	"id_line": {"zh": "%s %s：%s · %s", "en": "%s %s: %s · %s"},
	"u_none": {"zh": "没牌", "en": "not held"},
	"u_held": {"zh": "持牌未触发", "en": "held, not triggered"},
	"u_used": {"zh": "实际使用", "en": "used"},
	"src_demo": {"zh": "仅演示（固定来袭样本）", "en": "demo only (fixed attack sample)"},
	"src_upstream": {"zh": "接上游事件", "en": "upstream events"},
	"none": {"zh": "无", "en": "none"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"m_replay": {"zh": "同一请求，回原结果", "en": "Same request: the first result"},
	"m_nothing": {"zh": "还没发过请求", "en": "Nothing sent yet"},
}

var practice: P07AndreusCombosPractice = null
var message := ""
var show_map := false
var show_ids := false
var trip_keys: Dictionary = {}
var act_keys: Dictionary = {}
var check_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null
var _ids_cache: Dictionary = {}


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node) -> P07AndreusCombosWindow:
	if host == null:
		return null
	var w := P07AndreusCombosWindow.new()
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
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	practice = PR.open(1, true)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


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
func restart() -> void:
	if _closed:
		return
	practice.reset(practice.trip, practice.lucky, practice.left0)
	message = ""
	_refresh()


func pick_trip(n: int) -> void:
	practice.reset(n, practice.lucky, practice.left0)
	message = ""
	_refresh()


func toggle_lucky() -> void:
	practice.reset(practice.trip, not practice.lucky, practice.left0)
	message = ""
	_refresh()


func toggle_zero() -> void:
	practice.reset(practice.trip, practice.lucky, -1 if practice.left0 == 0 else 0)
	message = ""
	_refresh()


func act(id: String) -> Dictionary:
	var r := practice.do(id)
	message = ""
	_refresh()
	return r


func resend_same() -> Dictionary:
	if practice.req_no == 0:
		message = tx("m_nothing")
		_refresh()
		return {}
	var r := practice.resend()
	message = tx("m_replay") if bool(r.get("ok", false)) and bool(r["res"].get("replay", false)) else practice.last_line(lang())
	_refresh()
	return r


func toggle_map() -> void:
	show_map = not show_map
	_refresh()


func toggle_ids() -> void:
	show_ids = not show_ids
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
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func event_lines() -> Array[String]:
	var res: Array[String] = []
	var f: Dictionary = practice.state["fight"]
	if f.is_empty():
		return res
	var l := lang()
	for rec in f["rows"]:
		var r := rec as Dictionary
		var at := PR.secs(int(r["t"]), l)
		var line := ""
		match String(r["side"]):
			"foe":
				line = tx("ev_foe") % [String(r["id"]), at, int(r["segments"]), D.text(String(r["src"]), l), int(r["layers_before"]),
					int(r["layers_after"]), int(r["loss"])]
			"me":
				line = tx("ev_me") % [String(r["id"]), at, tx("hit") if bool(r["hit"]) else tx("miss"), int(r["layers_before"]),
					int(r["layers_after"]), int(r["extra"])]
			_:
				line = tx("ev_loss") % [String(r["id"]), at, int(r["loss"])]
		if bool(r.get("same", false)):
			line += tx("ev_same")
		res.append(line)
	return res


func map_lines() -> Array[String]:
	var res: Array[String] = []
	var l := lang()
	for id in SC.MAP_ORDER:
		var r := SC.reach(SC.map_of(id))
		res.append(tx("map_line") % [SC.text(id, l), int(r["marks"]), tx("can_peek") if bool(r["probe"]) else tx("no_peek")])
	for step in SC.back_and_forth():
		var s := step as Dictionary
		var no := "" if bool(s["ok"]) else tx("aeb_no") % SC.text(String(s["why"]), l)
		res.append(tx("aeb") % [String(s["step"]), int(s["marks"]), int(s["steps"]), int(s["probe"]), no])
	for row in SC.table():
		var r := row as Dictionary
		res.append(tx("row") % [SC.text(String(r["id"]), l), int(r["extra"]), int(r["insight"]), int(r["left"]),
			PR.secs(int(r["foe"]), l), tx("ev_same") if bool(r["same"]) else ""])
	return res


func ids() -> Dictionary:
	if _ids_cache.is_empty():
		var states: Array = []
		for trip in TR.TRIP_IDS:
			for route in PR.ROUTES[trip]:
				states.append((PR.run_route(trip, route)["practice"] as P07AndreusCombosPractice).state)
		_ids_cache = TR.id_report(states)
	return _ids_cache


func id_lines() -> Array[String]:
	var res: Array[String] = []
	var rep := ids()
	var l := lang()
	for row in rep["rows"]:
		var r := row as Dictionary
		var per := PackedStringArray()
		var seen := {}
		for u in r["per"]:
			if not seen.has(u):
				seen[u] = true
				per.append(tx("u_" + String(u)))
		res.append(tx("id_line") % [String(r["id"]), C.name_of(String(r["id"]), l), " / ".join(per), tx("src_" + String(r["src"]))])
	return res


func hist_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = practice.history
	var from := maxi(0, all.size() - HIST_MAX)
	var l := lang()
	for i in range(from, all.size()):
		var h := all[i] as Dictionary
		var line := PR.label_of(h, l)
		if not bool(h["ok"]):
			line += " → " + PR.why_text(String(h["why"]), l)
		res.append("%d. %s" % [i + 1, line])
	return res


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var res: Array = []
	if box == null:
		return ""
	for nd in box.find_children("*", "", true, false):
		if nd is Label:
			res.append((nd as Label).text)
		elif nd is Button:
			res.append((nd as Button).text)
	return "\n".join(res)
#endregion


#region drawing
func _line_in(box: Node, line: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = line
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


func _chip(flow: HFlowContainer, label: String, cb: Callable, disabled: bool = false, on: bool = false) -> Button:
	var b := StoneChip.make(label, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	b.disabled = disabled
	flow.add_child(b)
	return b


func _all_keys() -> Array:
	return [["t", trip_keys], ["a", act_keys], ["k", check_keys]]


## The keys shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in _all_keys():
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func _trip_group() -> void:
	_line_in(_list, tx("g_trip"), 17, GOLD)
	var f := _flow(_list, "Trips")
	for n in TR.TRIP_IDS:
		trip_keys[str(n)] = _chip(f, tx("k_trip") % n, pick_trip.bind(n), false, practice.trip == n)
	trip_keys["lucky"] = _chip(f, tx("k_lucky"), toggle_lucky, false, practice.lucky)
	trip_keys["zero"] = _chip(f, tx("k_zero"), toggle_zero, false, practice.left0 == 0)


func _step_group() -> void:
	_line_in(_list, tx("g_step"), 17, GOLD)
	var f := _flow(_list, "Step")
	for b in practice.buttons(lang()):
		var row := b as Dictionary
		act_keys[String(row["id"])] = _chip(f, String(row["label"]), act.bind(String(row["id"])), String(row["why"]) != "")
	for b in practice.buttons(lang()):
		var row := b as Dictionary
		if String(row["why"]) != "":
			var fmt := "%s：%s" if lang() == "zh" else "%s: %s"
			_line_in(_list, fmt % [String(row["label"]), PR.why_text(String(row["why"]), lang())], 13, DIM)
	_reveal_at = f


func _check_group() -> void:
	_line_in(_list, tx("g_check"), 17, GOLD)
	var f := _flow(_list, "Check")
	check_keys["same"] = _chip(f, tx("k_same"), resend_same, practice.req_no == 0)
	check_keys["map"] = _chip(f, tx("k_map"), toggle_map, false, show_map)
	check_keys["ids"] = _chip(f, tx("k_ids"), toggle_ids, false, show_ids)


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	_reveal_at = null
	_trip_group()
	_step_group()
	_check_group()


func _section(title_text: String, lines: Array[String], px: int, ink: Color) -> void:
	if lines.is_empty():
		return
	_line_in(_right, title_text, 17, GOLD)
	for line in lines:
		_line_in(_right, line, px, ink)


func _refresh_right() -> void:
	_clear(_right)
	if message != "":
		_line_in(_right, message, 17, GOLD)
	var trip_lines: Array[String] = []
	for line in practice.lines(lang()):
		trip_lines.append(String(line))
	_section(tx("g_lines"), trip_lines, 15, INK)
	if show_ids:
		var rep := ids()
		var missing: Array = rep["missing"]
		_section(tx("g_ids") % [(rep["tested"] as Array).size(), ", ".join(PackedStringArray(missing)) if not missing.is_empty() else tx("none")],
			id_lines(), 13, INK)
	if show_map:
		_section(tx("g_map"), map_lines(), 13, INK)
	_section(tx("g_events"), event_lines(), 13, INK)
	_section(tx("g_hist"), hist_lines(), 13, DIM)


func _refresh() -> void:
	if _closed or _list == null:
		return
	var keys := chips()
	var focused := ""
	for k in keys:
		var b := keys[k] as Control
		if is_instance_valid(b) and b.has_focus():
			focused = k
	_refresh_list()
	_refresh_right()
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := _list.get_parent() as ScrollContainer
	if _reveal_at != null and is_instance_valid(_reveal_at):
		sc.ensure_control_visible(_reveal_at)
#endregion
