## P07-T02 sun trial window ("把白昼的增量留到夜里"). Marked "practice only". Left: the sample, both weapons with their
## damage and cooldown, the day / night boundaries and when each weapon strikes on the original path, the foe's guard;
## [Try it] opens one line of goal and can be folded away, the choices stay; the weapon that takes the light at night
## and how long the fight goes. Right, only after [Fight]: the original path and the carry side by side (the day's first
## hit, the picked weapon's night hit, all dealt, the end), what the day gave up, what the night really added and the
## net apart, the other weapon that struck first that night and left it, each night take with what it did to the foe,
## and (goal open) whether the picked weapon really dealt more at night, or the gap. [Hint] adds one level per press
## (who still strikes after nightfall, then whether the picked hit gets through and what can change), never changes a
## choice. [Again] fights the same choice again (nothing carried over), [Undo], [Reset], [Back] (focus goes back to the
## opener). Every change clears the result and the hints. Nothing is saved.
class_name P07TrialSunWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "日神 · 把白昼的增量留到夜里（演练）", "en": "Sun · keep the day's share for the night (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_p_a1": {"zh": "借样：40 与 80", "en": "Borrowed: 40 and 80"},
	"s_p_even": {"zh": "两件原样", "en": "Two weapons as they are"},
	"s_p_block": {"zh": "对手格挡 38", "en": "Foe blocks 38"},
	"s_p_guard": {"zh": "对手夜里格挡更高", "en": "Foe blocks more at night"},
	"s_p_short": {"zh": "对手白昼就倒", "en": "Foe falls by day"},
	"s_s_drained": {"zh": "单件耐力见底", "en": "One weapon, out of stamina"},
	"f_weapon": {"zh": "%s：伤害 %s，每 %s 秒", "en": "%s: damage %s, every %s s"},
	"f_borrowed": {"zh": "（借了数字，只供演练）", "en": " (borrowed numbers, practice only)"},
	"f_phases": {"zh": "昼 %s–%s 秒 · 夜 %s–%s 秒 · 昼 %s–%s 秒 · 夜 %s–%s 秒", "en": "Day %s–%s s · night %s–%s s · day %s–%s s · night %s–%s s"},
	"f_times": {"zh": "%s 原样出手：%s 秒", "en": "%s strikes at: %s s"},
	"f_foe": {"zh": "对手生命 %s", "en": "Foe Health %s"},
	"f_block": {"zh": "，格挡 %s", "en": ", block %s"},
	"f_shield": {"zh": "，带圆盾，夜里格挡更高", "en": ", a round shield that blocks more at night"},
	"f_drained": {"zh": "你的耐力只有 30，每秒回 0.2", "en": "Your stamina is 30, 0.2 back a second"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：让你挑的那件在夜里，比原样同一下实际多打出伤害。", "en": "Goal: make the weapon you pick really deal more at night than the same hit did before."},
	"g_recv": {"zh": "夜里接收者", "en": "Takes it at night"},
	"g_length": {"zh": "战斗时长", "en": "Fight length"},
	"l_day": {"zh": "%s 秒（白昼内）", "en": "%s s (by day)"},
	"l_night": {"zh": "%s 秒（一昼一夜）", "en": "%s s (a day and a night)"},
	"l_long": {"zh": "%s 秒（两昼两夜）", "en": "%s s (two days, two nights)"},
	"r_rule": {"zh": "每个白昼第一下合格命中让出基础 %s%% 的昼增量；紧接的夜里，你挑的那件第一下合格命中加回同一笔。别的件先中不截走，下个白昼或战斗结束就作废。", "en": "Each day, the first qualifying hit gives up the basic %s%% day share; in the night right after, the weapon you pick gets the same amount on its first qualifying hit. Other weapons do not take it; the next day or the end drops it."},
	"k_fight": {"zh": "打一场对照", "en": "Fight"},
	"k_again": {"zh": "原条件重试", "en": "Again"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重置", "en": "Reset"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好接收者和战斗时长，点【打一场对照】", "en": "Not fought yet: pick the weapon and the length, then press Fight"},
	"tag": {"zh": "实战（真实对战，同一种子）", "en": "Real fight (same seed both times)"},
	"c_row": {"zh": "这一下", "en": "Hit"},
	"c_base": {"zh": "原样", "en": "Original"},
	"c_carry": {"zh": "借明", "en": "Carry"},
	"c_day": {"zh": "白昼第一下", "en": "Day's first hit"},
	"c_night": {"zh": "接收者夜里", "en": "Picked, at night"},
	"c_dealt": {"zh": "共打出", "en": "All dealt"},
	"c_end": {"zh": "结局", "en": "End"},
	"cell": {"zh": "%s 秒 %s %s", "en": "%s s %s %s"},
	"cell_none": {"zh": "没有", "en": "none"},
	"o_foe_down": {"zh": "第 %s 秒对手倒下", "en": "Foe down at %s s"},
	"o_time": {"zh": "打满 %s 秒", "en": "Full %s s"},
	"x_split": {"zh": "白天少打 %s · 夜里实增 %s · 整场净差 %s", "en": "Day lost %s · night really added %s · net %s"},
	"x_pass": {"zh": "%s 秒 %s 夜里先中：放过，不截走", "en": "%s s %s struck first that night: left it, did not take it"},
	"x_take": {"zh": "%s 秒 %s 取回 %s：对手掉 %s → %s，实增 %s", "en": "%s s %s took %s back: the foe lost %s → %s, really +%s"},
	"x_take_blocked": {"zh": "（被挡下，对手掉的一样）", "en": " (blocked: the foe lost the same)"},
	"x_take_kill": {"zh": "（这一下对手照样倒下）", "en": " (the foe fell from it anyway)"},
	"x_closed": {"zh": "这一战借明不开：%s", "en": "No carry this fight: %s"},
	"v_met": {"zh": "达成：%s在夜里比原样同一下多打出 %s。还可以换一种做法再试。", "en": "Done: %s really dealt %s more at night than the same hit before. You can still try another way."},
	"v_miss": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_closed": {"zh": "这一战借明没开", "en": "the carry is off this fight"},
	"g_no_night": {"zh": "战斗在入夜前就结束了", "en": "the fight ended before night"},
	"g_not_given": {"zh": "白昼没有一下让出", "en": "no day hit gave anything up"},
	"g_not_taken": {"zh": "让出了，但你挑的那件当夜没出手，没有接到", "en": "given up, but the picked weapon did not strike that night: never received"},
	"g_blocked": {"zh": "接到了，但多出的全被挡住，对手掉的一样", "en": "received, but the guard took all of it: the foe lost the same"},
	"g_overkill": {"zh": "接到了，但这一下对手照样倒下，多出的没处落", "en": "received, but the foe fell from that hit anyway"},
	"g_unsure": {"zh": "接到了，但这一下的变化核对不了", "en": "received, but the change can not be checked"},
	"h_title": {"zh": "提示 %d/%d", "en": "Hint %d/%d"},
	"h_night_at": {"zh": "第 %s 秒入夜", "en": "Night falls at %s s"},
	"h_ends_before": {"zh": "这一战第 %s 秒就结束了，在入夜之前", "en": "This fight ended at %s s, before night"},
	"h_strikes": {"zh": "入夜后%s第一下在第 %s 秒%s", "en": "After nightfall %s first strikes at %s s%s"},
	"h_no_strike": {"zh": "入夜后%s一下都没出手%s", "en": "After nightfall %s never strikes%s"},
	"h_picked": {"zh": "（你挑的）", "en": " (your pick)"},
	"h_guard": {"zh": "你挑的那下多带 %s，可落到对手身上是 %s（原样 %s）：穿不过防御", "en": "Your pick's hit carried %s more, yet the foe took %s (before: %s): it does not get through"},
	"h_overkill": {"zh": "对手在那一下就倒了，多出的没处落", "en": "The foe fell on that hit, the extra had nowhere to go"},
	"h_change_length": {"zh": "可以调的：战斗时长", "en": "What you can change: the fight length"},
	"h_change_receiver": {"zh": "可以调的：夜里接收者", "en": "What you can change: the weapon that takes it"},
	"h_change_sample": {"zh": "可以调的：样本", "en": "What you can change: the sample"},
}

var sample := P07TrialSun.S_A1
var recv := "b"
var length := P07TrialSun.L_NIGHT
var goal_open := false
var result: Dictionary = {}
var hint_level := 0
var history: Array = []
var sample_keys: Dictionary = {}
var recv_keys: Dictionary = {}
var length_keys: Dictionary = {}
var try_key: Button = null
var fight_key: Button = null
var again_key: Button = null
var undo_key: Button = null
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
var _to_hint := false
var _timeline: Dictionary = {}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func open(host: Node, at: String = P07TrialSun.S_A1) -> P07TrialSunWindow:
	if host == null:
		return null
	var w := P07TrialSunWindow.new()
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
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	fight_key = UiTheme.make_stone_button(tx("k_fight"), fight)
	again_key = UiTheme.make_stone_button(tx("k_again"), again)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [fight_key, again_key, undo_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_enter(at)
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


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
func choice() -> Dictionary:
	return {"sample": sample, "recv": recv, "length": length}


## The sample's start: the last weapon takes it (the only one for a single), one day and one night
func _enter(at: String) -> void:
	sample = at if at in P07TrialSun.SAMPLES else P07TrialSun.S_A1
	recv = P07TrialSun.keys_of(sample)[-1]
	length = P07TrialSun.L_NIGHT
	_timeline = P07TrialSun.timeline(sample)
	_clear_result()
	_refresh()
	_keep_left = 0


func _clear_result() -> void:
	result = {}
	hint_level = 0


func _changing() -> void:
	history.append(choice())
	_clear_result()


func pick_sample(at: String) -> void:
	if _closed or at == sample or not (at in P07TrialSun.SAMPLES):
		return
	_changing()
	_enter(at)
	_anchor = sample_keys.get(sample, null)


func pick_recv(k: String) -> void:
	if _closed or k == recv or not (k in P07TrialSun.keys_of(sample)):
		return
	_changing()
	recv = k
	_refresh()
	_anchor = recv_keys.get(k, null)


func pick_length(l: String) -> void:
	if _closed or l == length or not (l in P07TrialSun.LENGTHS):
		return
	_changing()
	length = l
	_refresh()
	_anchor = length_keys.get(l, null)


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	if not goal_open:
		hint_level = 0
	_refresh()
	_anchor = try_key


func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07TrialSun.attempt(sample, recv, length)
	hint_level = 0
	_refresh()
	return result


func again() -> Dictionary:
	if _closed or result.is_empty():
		return {}
	return fight()


func undo() -> void:
	if _closed or history.is_empty():
		return
	var c: Dictionary = history.pop_back()
	if String(c["sample"]) != sample:
		sample = String(c["sample"])
		_timeline = P07TrialSun.timeline(sample)
	recv = String(c["recv"])
	length = String(c["length"])
	_clear_result()
	_refresh()


func reset() -> void:
	if _closed:
		return
	history.clear()
	_enter(sample)


func hint() -> void:
	if not can_hint():
		return
	hint_level += 1
	_refresh()
	_to_hint = true


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and not bool(result.get("met", false)) and hint_level < P07TrialSun.HINT_MAX


func close_window() -> void:
	if _closed:
		return
	_closed = true
	_clear_result()
	history.clear()
	if on_close.is_valid():
		on_close.call()
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return num(fp)


func signed(fp: int) -> String:
	return ("+" if fp > 0 else "") + num(fp)


func weapon_name(k: String) -> String:
	var d := P07SunCarryPractice.weapon_def(sample, k)
	return Names.of(d) if d != null else k


func weapon_lines() -> Array[String]:
	var out: Array[String] = []
	for k in P07TrialSun.keys_of(sample):
		var w := P07TrialSun.weapon(sample, k)
		var line := tx("f_weapon") % [weapon_name(k), num(StatMath.from_float(float(w["damage"]))), num(StatMath.from_float(float(w["cooldown"])))]
		if P07SunCarryPractice.is_borrowed(sample):
			line += tx("f_borrowed")
		out.append(line)
	return out


func phase_line() -> String:
	var args: Array = []
	for p in P07TrialSun.phases():
		args.append(num(int((p as Dictionary)["from"])))
		args.append(num(int((p as Dictionary)["to"])))
	return tx("f_phases") % args


## When each weapon strikes on the original path (within the long fight, until the foe falls)
func time_lines() -> Array[String]:
	var out: Array[String] = []
	for k in P07TrialSun.keys_of(sample):
		var ts: PackedStringArray = []
		for t in _timeline.get(k, []):
			ts.append(num(int(t)))
		out.append(tx("f_times") % [weapon_name(k), ("、" if UiText.lang == "zh" else ", ").join(ts)])
	return out


func foe_line() -> String:
	var f := P07TrialSun.foe(sample)
	var line := tx("f_foe") % num(StatMath.from_float(float(f["hp"])))
	if float(f["block"]) > 0.0:
		line += tx("f_block") % num(StatMath.from_float(float(f["block"])))
	if bool(f["shield"]):
		line += tx("f_shield")
	return line


func _cell(r: Dictionary, row: Dictionary, side: String) -> String:
	if row.is_empty():
		return tx("cell_none")
	return tx("cell") % [secs(int(row["t"])), weapon_name(String(row["key"])), num(int(row[side]))]


func end_cell(r: Dictionary) -> String:
	if int(r.get("dead_at", -1)) >= 0:
		return tx("o_foe_down") % secs(int(r["dead_at"]))
	return tx("o_time") % secs(int(r["end"]))


func split_line(a: Dictionary) -> String:
	return tx("x_split") % [num(-int(a["lost"])), num(int(a["gained"])), signed(int(a["net"]))]


func pass_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for raw in a.get("passes", []):
		var p := raw as Dictionary
		out.append(tx("x_pass") % [secs(int(p["t"])), weapon_name(String(p["key"]))])
	return out


func take_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for raw in a.get("nights", []):
		var n := raw as Dictionary
		var line := tx("x_take") % [secs(int(n["t"])), weapon_name(String(n["key"])), num(int(n["diff"])), num(int(n["base"])), num(int(n["carry"])), num(int(n["change"]))]
		if int(n["change"]) <= 0:
			line += tx("x_take_kill") if int(n["final"]) > int(n["final_other"]) else tx("x_take_blocked")
		out.append(line)
	return out


func verdict_line(a: Dictionary) -> String:
	if bool(a.get("met", false)):
		var best := 0
		for raw in a.get("nights", []):
			if bool((raw as Dictionary)["sure"]):
				best += maxi(0, int((raw as Dictionary)["change"]))
		return tx("v_met") % [weapon_name(String(a["recv"])), num(best)]
	var parts: PackedStringArray = []
	for g in a.get("gaps", []):
		parts.append(tx("g_" + String(g)))
	return tx("v_miss") % ("，" if UiText.lang == "zh" else ", ").join(parts)


func hint_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for level in range(1, hint_level + 1):
		for raw in P07TrialSun.hint(a, level):
			var h := raw as Dictionary
			var key := String(h["key"])
			match key:
				"night_at", "ends_before":
					out.append(tx("h_" + key) % secs(int(h["t"])))
				"strikes":
					out.append(tx("h_strikes") % [weapon_name(String(h["weapon"])), secs(int(h["t"])), tx("h_picked") if bool(h["picked"]) else ""])
				"no_strike":
					out.append(tx("h_no_strike") % [weapon_name(String(h["weapon"])), tx("h_picked") if bool(h["picked"]) else ""])
				"guard":
					out.append(tx("h_guard") % [num(int(h["diff"])), num(int(h["final"])), num(int(h["base"]))])
				_:
					out.append(tx("h_" + key))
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
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	recv_keys.clear()
	length_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var row := _flow(_list, "Samples")
	for s in P07TrialSun.SAMPLES:
		var at := s
		sample_keys[s] = _chip(row, tx("s_" + s), s == sample, func(): pick_sample(at))
	for line in weapon_lines():
		_line_in(_list, line, 16, INK)
	_line_in(_list, foe_line(), 15, INK)
	if sample == P07TrialSun.S_DRAINED:
		_line_in(_list, tx("f_drained"), 14, DIM)
	_line_in(_list, phase_line(), 15, DIM)
	for line in time_lines():
		_line_in(_list, line, 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal"), 16, GOLD)
	_line_in(_list, tx("g_recv"), 17, GOLD)
	var a := _flow(_list, "Receiver")
	for k in P07TrialSun.keys_of(sample):
		var at := k
		recv_keys[k] = _chip(a, weapon_name(k), recv == k, func(): pick_recv(at))
	_line_in(_list, tx("g_length"), 17, GOLD)
	var c := _flow(_list, "Length")
	for l in P07TrialSun.LENGTHS:
		var at := l
		length_keys[l] = _chip(c, tx("l_" + l) % num(StatMath.from_float(P07TrialSun.run_seconds(l))), length == l, func(): pick_length(at))
	_line_in(_list, tx("r_rule") % num(StatMath.from_float(P07SunCarry.basic())), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	var base: Dictionary = result["base"]
	var carry: Dictionary = result["carry"]
	_line_in(_right, tx("tag"), 15, DIM)
	var closed := String((result["account"] as Dictionary).get("closed", ""))
	if closed != "":
		_line_in(_right, tx("x_closed") % closed, 15, GOLD)
	var grid := UiTheme.grid(3, 8)
	grid.name = "Side"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(grid)
	for text in [tx("c_row"), tx("c_base"), tx("c_carry")]:
		_line_in(grid, text, 15, GOLD)
	_line_in(grid, tx("c_day"), 15, INK)
	_line_in(grid, _cell(base, result["day"], "base"), 15, INK)
	_line_in(grid, _cell(carry, result["day"], "carry"), 15, INK)
	_line_in(grid, tx("c_night"), 15, INK)
	_line_in(grid, _cell(base, result["night"], "base"), 15, INK)
	_line_in(grid, _cell(carry, result["night"], "carry"), 15, INK)
	_line_in(grid, tx("c_dealt"), 15, INK)
	_line_in(grid, num(int(base["dealt"])), 15, INK)
	_line_in(grid, num(int(carry["dealt"])), 15, INK)
	_line_in(grid, tx("c_end"), 15, INK)
	_line_in(grid, end_cell(base), 15, DIM)
	_line_in(grid, end_cell(carry), 15, DIM)
	_line_in(_right, split_line(result), 16, GOLD)
	for line in pass_lines(result):
		_line_in(_right, line, 15, INK)
	for line in take_lines(result):
		_line_in(_right, line, 15, INK)
	if not goal_open:
		return
	_line_in(_right, verdict_line(result), 16, GOOD if bool(result["met"]) else GOLD)
	if hint_level > 0:
		_line_in(_right, tx("h_title") % [hint_level, P07TrialSun.HINT_MAX], 15, GOLD)
		for line in hint_lines(result):
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	again_key.disabled = result.is_empty()
	undo_key.disabled = history.is_empty()
	hint_key.disabled = not can_hint()
	hint_key.visible = goal_open


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	_to_hint = false
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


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
