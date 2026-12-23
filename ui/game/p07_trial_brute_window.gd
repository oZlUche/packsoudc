## P07-T03 brute trial window ("让晚一击吃到压怒"). Marked "practice only". Left: the sample, the rage's real numbers
## (stacks per Health, how long a gain lasts, damage per stack), the foe's blows, your weapon, when you strike on the
## original path; [Try it] opens one line of goal and can be folded away, the choices stay; the rhythm, how long the
## fight goes and whether to hold the rage. Right, only after [Fight]: which gain is held and when each part comes in
## and fades, then the timeline of own hits on the original path and the chosen one side by side (the stacks each hit
## had, what the foe lost, the change, marked as the early cost or the late gain), the early cost, the late gain and the
## net apart, and (goal open) whether a hit after the original rage ran out really dealt more for the held part, or the
## gap. [Hint] adds one level per press (first the hit that would lose its rage, then whether this fight turns stacks
## into damage and what can change), never changes a choice. [Again] fights the same choice again, [Undo], [Reset],
## [Back] (focus goes back to the opener). Every change clears the result and the hints. Nothing is saved.
class_name P07TrialBruteWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 480, 586)
const REPORT_RECT := Rect2(526, 60, 632, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "蛮神 · 让晚一击吃到压怒（演练）", "en": "Brute · let a late hit have the held rage (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_a1_fast": {"zh": "借样：一次得 8 层", "en": "Borrowed: 8 stacks at once"},
	"s_a1_odd": {"zh": "借样：一次得 5 层", "en": "Borrowed: 5 stacks at once"},
	"s_a1_bare": {"zh": "没有按怒气增伤的牌", "en": "No per-stack damage card"},
	"s_a2_block": {"zh": "第一下被全挡", "en": "First blow fully blocked"},
	"s_a2_overlap": {"zh": "两笔重叠", "en": "Two gains overlap"},
	"s_a2_blood": {"zh": "带%s", "en": "With %s"},
	"f_rage": {"zh": "怒气：每掉 %s 点生命得 1 层，每一笔持续 %s 秒", "en": "Rage: 1 stack per %s Health lost, each gain lasts %s s"},
	"f_per": {"zh": "；每层伤害 +%s%%", "en": "; +%s%% damage per stack"},
	"f_no_per": {"zh": "；没有按层增伤", "en": "; nothing adds damage per stack"},
	"f_blow": {"zh": "第 %s 秒打你 %s", "en": "hits you for %s at %s s"},
	"f_foe": {"zh": "对手：%s", "en": "Foe: %s"},
	"f_block": {"zh": "你的格挡 %s", "en": "Your block %s"},
	"f_weapon": {"zh": "你的武器：伤害 %s（借了数字，只供演练）", "en": "Your weapon: damage %s (borrowed numbers, practice only)"},
	"f_times": {"zh": "你原样出手：%s 秒", "en": "You strike at: %s s"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：原有怒气到期以后，至少有一击因为暂存的那部分实际多打出伤害。", "en": "Goal: after the rage you had has run out, at least one hit really deals more because of the held part."},
	"g_rhythm": {"zh": "出手节奏", "en": "Rhythm"},
	"r_quick": {"zh": "每 %s 秒", "en": "Every %s s"},
	"r_fast": {"zh": "每 %s 秒", "en": "Every %s s"},
	"r_slow": {"zh": "每 %s 秒", "en": "Every %s s"},
	"g_length": {"zh": "交手时长", "en": "Fight length"},
	"l_early": {"zh": "%s 秒结束", "en": "Ends at %s s"},
	"l_full": {"zh": "打满 %s 秒", "en": "Full %s s"},
	"g_hold": {"zh": "这一战", "en": "This fight"},
	"k_keep": {"zh": "保持原样", "en": "Keep as is"},
	"k_held": {"zh": "压一半怒气", "en": "Hold half the rage"},
	"r_rule": {"zh": "压怒：每战第一笔真正受伤得到、至少 %s 层的怒气，一半（向下取整）暂存，其余即时生效；暂存的在原持续时间过半时进入，再持续原来那么久。同一拍出手用这一拍更新前的层数。", "en": "Hold: each fight, the first rage gain of at least %s stacks really taken from damage: half of it (rounded down) is held, the rest works at once; the held part comes in when half the time has passed and lasts the full time from then. A hit on the same beat uses the stacks from before that beat."},
	"k_fight": {"zh": "打一场对照", "en": "Fight"},
	"k_again": {"zh": "原条件重试", "en": "Again"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重置", "en": "Reset"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好节奏、时长和这一战的做法，点【打一场对照】", "en": "Not fought yet: pick the rhythm, the length and this fight's choice, then press Fight"},
	"tag": {"zh": "实战（真实对战，同一种子）", "en": "Real fight (same seed both times)"},
	"x_split": {"zh": "第 %s 秒得 %s 层：即用 %s 层到第 %s 秒散 · 暂存 %s 层第 %s 秒进入、第 %s 秒散", "en": "%s stacks at %s s: %s work now until %s s · %s held, in at %s s, gone at %s s"},
	"x_plain": {"zh": "第 %s 秒得 %s 层，第 %s 秒散（这一战没有压怒）", "en": "%s stacks at %s s, gone at %s s (nothing held this fight)"},
	"x_none": {"zh": "这一战没有一笔够两层的怒气", "en": "No rage gain of two stacks or more this fight"},
	"x_lapse": {"zh": "暂存的 %s 层没能进入，不带到下一战", "en": "The %s held stacks never came in; nothing is carried over"},
	"c_time": {"zh": "出手", "en": "Hit"},
	"c_base": {"zh": "原样", "en": "Original"},
	"c_chosen": {"zh": "你的选择", "en": "Your choice"},
	"c_change": {"zh": "对手多掉", "en": "Foe lost more"},
	"c_at": {"zh": "%s 秒", "en": "%s s"},
	"c_hit": {"zh": "%s 层 · %s", "en": "%s stacks · %s"},
	"c_wait": {"zh": "（暂存 %s）", "en": " (%s held)"},
	"p_early": {"zh": "\n早段代价", "en": "\nearly cost"},
	"p_late": {"zh": "\n晚击受益", "en": "\nlate gain"},
	"p_stacks": {"zh": "\n层数 %s", "en": "\nstacks %s"},
	"x_sum": {"zh": "早段代价 %s · 晚击受益 %s · 整场净差 %s", "en": "Early cost %s · late gain %s · net %s"},
	"x_end": {"zh": "末次结算 %s 秒", "en": "Last beat %s s"},
	"v_met": {"zh": "达成：第 %s 秒那一击原有怒气已散，暂存的层让对手多掉 %s。还可以换一种做法再试。", "en": "Done: at %s s the rage you had was gone, and the held stacks made the foe lose %s more. You can still try another way."},
	"v_miss": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_not_held": {"zh": "这一战没有压怒，和原样一样", "en": "nothing was held: the same as the original"},
	"g_closed": {"zh": "这一战压不了", "en": "holding is off this fight"},
	"g_no_split": {"zh": "没有一笔够两层的怒气", "en": "no rage gain of two stacks or more"},
	"g_not_in": {"zh": "暂存的层没能进入", "en": "the held stacks never came in"},
	"g_ended": {"zh": "战斗在原有怒气到期前就结束了，没有晚击", "en": "the fight ended before the rage you had ran out: no late hit"},
	"g_no_late": {"zh": "原有怒气散后到暂存散之前，你一下都没出手", "en": "you did not strike between the rage running out and the held part fading"},
	"g_no_source": {"zh": "晚击层数多了，但这场没有按层增伤，伤害没变", "en": "the late hit had more stacks, but nothing here adds damage per stack: the damage is the same"},
	"g_no_change": {"zh": "晚击层数多了，但对手掉的一样", "en": "the late hit had more stacks, but the foe lost the same"},
	"h_title": {"zh": "提示 %d/%d", "en": "Hint %d/%d"},
	"h_no_batch": {"zh": "这一战没有一笔够两层的怒气可压", "en": "No rage gain of two stacks or more to hold this fight"},
	"h_lose_at": {"zh": "原样：第 %s 秒得的 %s 层，第 %s 秒散", "en": "Original: the %s stacks from %s s fade at %s s"},
	"h_late_hit": {"zh": "原样第 %s 秒那一击已经没有这笔怒气（暂存的能留到第 %s 秒）", "en": "On the original path the hit at %s s no longer has them (a held part lasts until %s s)"},
	"h_no_late_hit": {"zh": "原有怒气散后到第 %s 秒之间，你没有出手", "en": "You do not strike after the rage fades and before %s s"},
	"h_ends_before": {"zh": "这一战第 %s 秒就结束了，在怒气散之前", "en": "This fight ended at %s s, before the rage fades"},
	"h_per_stack": {"zh": "这场每层伤害 +%s%%：层数多，这一击就多打", "en": "Here each stack adds %s%% damage: more stacks, a bigger hit"},
	"h_no_source": {"zh": "这场没有按层增伤：层数多了伤害也不变", "en": "Nothing here adds damage per stack: more stacks change nothing"},
	"h_try_hold": {"zh": "可以调的：这一战的做法", "en": "What you can change: this fight's choice"},
	"h_change_length": {"zh": "可以调的：交手时长", "en": "What you can change: the fight length"},
	"h_change_rhythm": {"zh": "可以调的：出手节奏", "en": "What you can change: the rhythm"},
	"h_change_sample": {"zh": "可以调的：样本", "en": "What you can change: the sample"},
}

var sample := P07TrialBrute.S_FAST
var rhythm := P07TrialBrute.R_FAST
var length := P07TrialBrute.L_FULL
var held := true
var goal_open := false
var result: Dictionary = {}
var hint_level := 0
var history: Array = []
var sample_keys: Dictionary = {}
var rhythm_keys: Dictionary = {}
var length_keys: Dictionary = {}
var hold_keys: Dictionary = {}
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
var _times: Array = []


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func open(host: Node, at: String = P07TrialBrute.S_FAST) -> P07TrialBruteWindow:
	if host == null:
		return null
	var w := P07TrialBruteWindow.new()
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
	return {"sample": sample, "rhythm": rhythm, "length": length, "held": held}


## The sample's start: a 2 s weapon, the full fight, rage held
func _enter(at: String) -> void:
	sample = at if at in P07TrialBrute.SAMPLES else P07TrialBrute.S_FAST
	rhythm = P07TrialBrute.R_FAST
	length = P07TrialBrute.L_FULL
	held = true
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
	if _closed or at == sample or not (at in P07TrialBrute.SAMPLES):
		return
	_changing()
	_enter(at)
	_anchor = sample_keys.get(sample, null)


func pick_rhythm(r: String) -> void:
	if _closed or r == rhythm or not (r in P07TrialBrute.RHYTHMS):
		return
	_changing()
	rhythm = r
	_refresh()
	_anchor = rhythm_keys.get(r, null)


func pick_length(l: String) -> void:
	if _closed or l == length or not (l in P07TrialBrute.LENGTHS):
		return
	_changing()
	length = l
	_refresh()
	_anchor = length_keys.get(l, null)


func pick_hold(on: bool) -> void:
	if _closed or on == held:
		return
	_changing()
	held = on
	_refresh()
	_anchor = hold_keys.get(on, null)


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
	result = P07TrialBrute.attempt(sample, rhythm, length, held)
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
	sample = String(c["sample"])
	rhythm = String(c["rhythm"])
	length = String(c["length"])
	held = bool(c["held"])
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
	return not _closed and goal_open and not result.is_empty() and not bool(result.get("met", false)) and hint_level < P07TrialBrute.HINT_MAX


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


static func _f(v: float) -> String:
	return num(StatMath.from_float(v))


func signed(fp: int) -> String:
	return ("+" if fp > 0 else "") + num(fp)


func _sep() -> String:
	return "、" if UiText.lang == "zh" else ", "


func sample_name(s: String) -> String:
	if s == P07TrialBrute.S_BLOOD:
		return tx("s_" + s) % P07BruteDelayPractice.card_name("blood")
	return tx("s_" + s)


func rage_line() -> String:
	var rg := P07TrialBrute.rage(sample)
	var line := tx("f_rage") % [_f(float(rg["hp_per"])), num(int(rg["dur"]))]
	if (rg["sources"] as Array).has(P07BruteDelay.S_DAMAGE):
		line += tx("f_per") % _f(float(rg["damage_per"]))
	else:
		line += tx("f_no_per")
	return line


func foe_line() -> String:
	var f := P07TrialBrute.facts(sample)
	var blows: PackedStringArray = []
	for b in f["blows"]:
		blows.append(tx("f_blow") % ([secs(int(b[0])), _f(float(b[1]))] if UiText.lang == "zh" else [_f(float(b[1])), secs(int(b[0]))]))
	return tx("f_foe") % _sep().join(blows)


func weapon_line() -> String:
	return tx("f_weapon") % _f(float(P07TrialBrute.facts(sample)["damage"]))


func time_line() -> String:
	var ts: PackedStringArray = []
	for t in _times:
		ts.append(secs(int(t)))
	return tx("f_times") % _sep().join(ts)


## The gain the hold acts on, or why there is none
func split_line(a: Dictionary) -> String:
	var bt: Dictionary = a.get("batch", {})
	if bt.is_empty():
		return tx("x_none")
	if not bool(a["held"]):
		return tx("x_plain") % ([secs(int(bt["t0"])), str(int(bt["n"])), secs(int(bt["now_end"]))] if UiText.lang == "zh" else [str(int(bt["n"])), secs(int(bt["t0"])), secs(int(bt["now_end"]))])
	var args := [secs(int(bt["t0"])), str(int(bt["n"]))] if UiText.lang == "zh" else [str(int(bt["n"])), secs(int(bt["t0"]))]
	return tx("x_split") % (args + [str(int(bt["now"])), secs(int(bt["now_end"])), str(int(bt["later"])), secs(int(bt["due"])), secs(int(bt["end"]))])


## One timeline row: [time, original, chosen, change]
func row_cells(r: Dictionary) -> Array[String]:
	var base := tx("c_hit") % [str(int(r["base_stacks"])), num(int(r["base_amount"]))]
	var mine := tx("c_hit") % [str(int(r["stacks"])), num(int(r["amount"]))]
	if int(r["waiting"]) > 0:
		mine += tx("c_wait") % str(int(r["waiting"]))
	var change := signed(int(r["change"])) if int(r["change"]) != 0 else "0"
	if String(r["phase"]) != "" and int(r["change"]) != 0:
		change += tx("p_" + String(r["phase"]))
	elif String(r["phase"]) != "":
		var d := int(r["stacks"]) - int(r["base_stacks"])
		change += tx("p_stacks") % (("+" if d > 0 else "") + str(d))
	return [tx("c_at") % secs(int(r["t"])), base, mine, change]


func sum_line(a: Dictionary) -> String:
	return tx("x_sum") % [num(int(a["cost"])), num(int(a["got"])), signed(int(a["net"]))]


func verdict_line(a: Dictionary) -> String:
	if bool(a.get("met", false)):
		var f: Dictionary = a["found"]
		return tx("v_met") % [secs(int(f["t"])), num(int(f["change"]))]
	var parts: PackedStringArray = []
	for g in a.get("gaps", []):
		parts.append(tx("g_" + String(g)))
	return tx("v_miss") % ("，" if UiText.lang == "zh" else ", ").join(parts)


func hint_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for level in range(1, hint_level + 1):
		for raw in P07TrialBrute.hint(a, level):
			var h := raw as Dictionary
			var key := String(h["key"])
			match key:
				"lose_at":
					out.append(tx("h_lose_at") % ([secs(int(h["t0"])), str(int(h["n"])), secs(int(h["t"]))] if UiText.lang == "zh" else [str(int(h["n"])), secs(int(h["t0"])), secs(int(h["t"]))]))
				"late_hit":
					out.append(tx("h_late_hit") % [secs(int(h["t"])), secs(int(h["until"]))])
				"no_late_hit":
					out.append(tx("h_no_late_hit") % secs(int(h["until"])))
				"ends_before":
					out.append(tx("h_ends_before") % secs(int(h["t"])))
				"per_stack":
					out.append(tx("h_per_stack") % _f(float(h["pct"])))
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
	rhythm_keys.clear()
	length_keys.clear()
	hold_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var row := _flow(_list, "Samples")
	for s in P07TrialBrute.SAMPLES:
		var at := s
		sample_keys[s] = _chip(row, sample_name(s), s == sample, func(): pick_sample(at))
	_line_in(_list, rage_line(), 15, INK)
	_line_in(_list, foe_line(), 15, INK)
	var f := P07TrialBrute.facts(sample)
	if float(f["block"]) > 0.0:
		_line_in(_list, tx("f_block") % _f(float(f["block"])), 15, INK)
	_line_in(_list, weapon_line(), 15, INK)
	_line_in(_list, time_line(), 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal"), 16, GOLD)
	_line_in(_list, tx("g_rhythm"), 17, GOLD)
	var a := _flow(_list, "Rhythm")
	for r in P07TrialBrute.RHYTHMS:
		var at := r
		rhythm_keys[r] = _chip(a, tx("r_" + r) % _f(P07TrialBrute.cooldown_of(r)), r == rhythm, func(): pick_rhythm(at))
	_line_in(_list, tx("g_length"), 17, GOLD)
	var b := _flow(_list, "Length")
	for l in P07TrialBrute.LENGTHS:
		var at := l
		length_keys[l] = _chip(b, tx("l_" + l) % _f(P07TrialBrute.seconds_of(l)), l == length, func(): pick_length(at))
	_line_in(_list, tx("g_hold"), 17, GOLD)
	var c := _flow(_list, "Hold")
	hold_keys[false] = _chip(c, tx("k_keep"), not held, func(): pick_hold(false))
	hold_keys[true] = _chip(c, tx("k_held"), held, func(): pick_hold(true))
	_line_in(_list, tx("r_rule") % str(P07BruteDelay.MIN_GAIN), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	_line_in(_right, tx("tag"), 15, DIM)
	_line_in(_right, split_line(result), 15, INK)
	var acc: Dictionary = result["account"]
	if not (acc.get("lapse", {}) as Dictionary).is_empty():
		_line_in(_right, tx("x_lapse") % str(int((acc["lapse"] as Dictionary).get("later", 0))), 15, GOLD)
	var grid := UiTheme.grid(4, 8)
	grid.name = "Timeline"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(grid)
	for text in [tx("c_time"), tx("c_base"), tx("c_chosen"), tx("c_change")]:
		_line_in(grid, text, 15, GOLD)
	for raw in result["rows"]:
		var r := raw as Dictionary
		var ink := GOOD if String(r["phase"]) == "late" else (GOLD if String(r["phase"]) == "early" else INK)
		for text in row_cells(r):
			_line_in(grid, text, 14, ink)
	_line_in(_right, sum_line(result), 16, GOLD)
	_line_in(_right, tx("x_end") % secs(int(result["end"])), 14, DIM)
	if not goal_open:
		return
	_line_in(_right, verdict_line(result), 16, GOOD if bool(result["met"]) else GOLD)
	if hint_level > 0:
		_line_in(_right, tx("h_title") % [hint_level, P07TrialBrute.HINT_MAX], 15, GOLD)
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
	_times = P07TrialBrute.strikes(sample, rhythm, length)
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
