## P07-T05 skill trial window ("在耐力刚好时让手"). Marked "practice only". Left: the sample, each weapon's stamina cost
## and ready time (to the hundredth, to the scheduler's step where two different times would look the same), stamina
## coming back, the fight's length, what is carried, the combo and the rule; [Try it] opens one line of goal and can be
## folded away at any time, the choices stay; who goes first (and gives way), who takes the turn, the starting stamina.
## Right, only after [Fight both]: the instant judged (or the two weapons' own times when they were never due at the same
## instant), (goal open) whether the goal was met or what is missing, then that instant as is and as chosen side by side
## (each turn in the scheduler's order with what it paid and its next ready time, the stamina left, the combo and any
## break, the strikes), what changed, the cost, the other instants both were due, and the hints. [Hint] says one level
## more per press (can the two pay together, then can the one taking over pay alone and what can be changed), never
## changes a choice.
## [Again] fights the same choice again, [Undo] takes back the last change, [Reset] goes back to the sample's start,
## [Back] closes and gives the caller its focus back. Every change clears the result and the hints. Nothing is saved; no
## real run, discovery or reward is touched. Opened by tools/p07/p07_trial_skill.gd and tests only.
class_name P07TrialSkillWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
## The table's first column, design pixels
const FIRST_COL := 112.0
## Room kept between a column's text and its scroll bar, design pixels
const PAD := 10.0

const TEXT := {
	"title": {"zh": "技巧 · 耐力刚好时让手（演练）", "en": "Skill · give way when stamina is tight (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_rack": {"zh": "三件同刻就绪", "en": "Three due at once"},
	"s_late": {"zh": "短剑晚一步", "en": "Sword a step late"},
	"s_crowd": {"zh": "三件都带上", "en": "All three carried"},
	"s_again": {"zh": "回耐后再同刻", "en": "Due again after recovery"},
	"f_weapon": {"zh": "%s：耗耐 %s，%s 秒就绪", "en": "%s: costs %s stamina, ready at %s s"},
	"f_regen": {"zh": "每秒回耐 %s", "en": "%s stamina back a second"},
	"f_no_regen": {"zh": "不回耐", "en": "No stamina comes back"},
	"f_length": {"zh": "这一战打 %s 秒，对手不出手", "en": "This fight runs %s s; the foe does not strike"},
	"f_carry_two": {"zh": "只带你选的两件", "en": "You carry only the two you pick"},
	"f_carry_all": {"zh": "三件都带着：没选的那件排在最后，同一刻也要耐力", "en": "All three are carried: the one not picked goes last and wants stamina at the same instant too"},
	"f_skill": {"zh": "技巧：武器每出手一次叠 1 层%s；耐力不够没出手就清零", "en": "Skill: each strike adds 1 %s; a weapon missing its turn for want of stamina clears it"},
	"f_borrowed": {"zh": "借样：武器耗耐、就绪与伤害（不暴击）、你的耐力和对手只供对照；出手先后与%s是真的", "en": "Borrowed: the weapons' costs, ready times and damage (no crits), your stamina and the foe are for the comparison only; the order of turns and the %s are real"},
	"r_rule": {"zh": "两件同一刻就绪时，先手可以把这一回合让给接手：照常进入冷却，不付耐力，不出手；接手的照常付耐力出手。两件各自付得起、合计付不起、没有第三件同一刻要耐力时才让，每战一次。", "en": "When both are due at the same instant, the first may let this turn go to the one taking over: it starts its cooldown as usual, pays nothing and does not strike; the other pays and strikes as usual. Only when each could pay alone but not both and nothing else due then wants stamina; once a fight."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：选同一刻就绪的两件、谁先和起始耐力，让本会缺耐的那件在这一刻照常出手，%s不断。", "en": "Goal: pick two weapons due at the same instant, which goes first and your starting stamina, so the one that would run short strikes then as usual and the %s holds."},
	"g_first": {"zh": "先手（让出的一方）", "en": "First (gives way)"},
	"g_second": {"zh": "接手", "en": "Takes the turn"},
	"g_stamina": {"zh": "起始耐力 %d", "en": "Starting stamina %d"},
	"k_less": {"zh": "−1", "en": "−1"},
	"k_more": {"zh": "+1", "en": "+1"},
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_again": {"zh": "原条件重试", "en": "Again"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重置", "en": "Reset"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好两件、谁先和起始耐力，点【打一场对照】。同一初态，原样和让手各打一场。", "en": "Not fought yet: pick the two, which goes first and your stamina, then press Fight both. The same start, once as is and once giving way."},
	"a_at": {"zh": "判定时刻：%s 秒（调度器原始时刻）", "en": "Instant judged: %s s (the scheduler's own time)"},
	"a_apart": {"zh": "两件没有在同一刻就绪：%s %s 秒，%s %s 秒（调度器原始时刻）", "en": "The two were never due at the same instant: %s at %s s, %s at %s s (the scheduler's own times)"},
	"h_base": {"zh": "原样", "en": "As is"},
	"h_trial": {"zh": "所选：%s让给%s", "en": "Chosen: %s gives way to %s"},
	"row_turns": {"zh": "这一刻，按先后", "en": "This instant, in turn"},
	"t_fired": {"zh": "%s出手，付 %s，下次 %s 秒", "en": "%s strikes, pays %s, next at %s s"},
	"t_free": {"zh": "%s额外出手，不付耐力", "en": "%s strikes again, pays nothing"},
	"t_skipped": {"zh": "%s耐力不够，错过出手，下次 %s 秒", "en": "%s lacks stamina and misses its turn, next at %s s"},
	"t_yield": {"zh": "%s让出这一次，不付耐力，下次 %s 秒", "en": "%s lets this turn go, pays nothing, next at %s s"},
	"row_left": {"zh": "剩耐力", "en": "Stamina left"},
	"c_layers": {"zh": "%d 层", "en": "%d"},
	"c_break": {"zh": "（断连，清掉 %d 层）", "en": " (broken, %d cleared)"},
	"row_fires": {"zh": "这一刻出手", "en": "Strikes now"},
	"c_times": {"zh": "%d 次", "en": "%d"},
	"x_change": {"zh": "改变的事件：%s", "en": "What changed: %s"},
	"x_item": {"zh": "%s原样%s、所选%s", "en": "%s %s as is, %s as chosen"},
	"x_sep": {"zh": "；", "en": "; "},
	"x_and": {"zh": "、", "en": ", "},
	"w_fired": {"zh": "出手付 %s", "en": "struck for %s"},
	"w_free": {"zh": "额外出手", "en": "struck again"},
	"w_skipped": {"zh": "缺耐", "en": "ran short"},
	"w_yield": {"zh": "让出", "en": "let it go"},
	"w_none": {"zh": "没动", "en": "did nothing"},
	"x_same": {"zh": "两边这一刻走法相同", "en": "Both went the same way at this instant"},
	"x_cost": {"zh": "代价：%s这一刻的一击让掉了（伤害 %s）；剩耐力 %s → %s", "en": "Cost: %s's strike at this instant is given up (damage %s); stamina left %s → %s"},
	"x_later": {"zh": "%s 秒 · 两件又同时就绪，不让：%s", "en": "%s s · both due together again, no giving way: %s"},
	"v_met": {"zh": "达成：%s 秒，%s让给了%s，%s付 %s 耐力出手，%s没断，这一刻没有多出手。还可以换一种选法再试。", "en": "Done: at %s s %s gave way to %s, %s paid %s stamina and struck, the %s held, and no strike more at that instant. You can still try another way."},
	"v_miss": {"zh": "还差：%s", "en": "Not yet: %s"},
	"v_folded": {"zh": "目标已收起，只看对照。", "en": "Goal hidden: the comparison only."},
	"g_not_together": {"zh": "两件没在同一刻就绪", "en": "the two were never due at the same instant"},
	"g_third": {"zh": "%s也在这一刻就绪，要耐力", "en": "%s is due at that instant too and wants stamina"},
	"g_zero_cost": {"zh": "有一件不耗耐力", "en": "one of them costs no stamina"},
	"g_short_yielder": {"zh": "耐力 %s，%s自己都付不起", "en": "stamina %s, %s cannot pay even alone"},
	"g_short_receiver": {"zh": "耐力 %s，%s自己付不起", "en": "stamina %s, %s cannot pay alone"},
	"g_both_afford": {"zh": "耐力 %s，两件都付得起，没有谁缺耐", "en": "stamina %s pays for both, nobody runs short"},
	"g_used": {"zh": "这一战已经让过", "en": "already given way this fight"},
	"g_missed": {"zh": "让了，但%s没能出手", "en": "given way, but %s did not strike"},
	"g_not_short": {"zh": "原样里%s这一刻没有缺耐", "en": "as is, %s did not run short at that instant"},
	"g_kept": {"zh": "原样里%s没断，谈不上保住", "en": "as is, the %s did not break, nothing to hold"},
	"g_broke": {"zh": "所选里%s还是断了", "en": "as chosen, the %s still broke"},
	"g_extra": {"zh": "所选这一刻出手比原样多", "en": "as chosen, more strikes at that instant than as is"},
	"g_closed": {"zh": "这一战没有让手：%s", "en": "no giving way this fight: %s"},
	"h_title": {"zh": "提示 %d/%d", "en": "Hint %d/%d"},
	"h_gap": {"zh": "　", "en": " · "},
	"h_together": {"zh": "这一刻有 %s 耐力，%s要 %s、%s要 %s，合计 %s：%s", "en": "At that instant you have %s stamina, %s needs %s and %s needs %s, %s together: %s"},
	"h_pays": {"zh": "付得清", "en": "enough"},
	"h_short": {"zh": "付不清", "en": "not enough"},
	"h_times": {"zh": "调度器里%s在 %s 秒、%s在 %s 秒就绪，不是同一刻", "en": "In the scheduler %s is due at %s s and %s at %s s: not the same instant"},
	"h_third": {"zh": "这一刻还有%s就绪，也要耐力", "en": "At that instant %s is due too and wants stamina"},
	"h_taker": {"zh": "接手的%s单独要 %s，有 %s：%s", "en": "%s, taking over, needs %s alone and you have %s: %s"},
	"h_first": {"zh": "先手%s单独要 %s，有 %s：也付不起", "en": "%s, going first, needs %s alone and you have %s: not enough either"},
	"h_can": {"zh": "付得起", "en": "it can pay"},
	"h_cannot": {"zh": "付不起", "en": "it cannot pay"},
	"h_vary_stamina": {"zh": "可以调的：起始耐力", "en": "What you can change: the starting stamina"},
	"h_vary_pick": {"zh": "可以调的：带哪两件", "en": "What you can change: which two you carry"},
	"h_vary_sample": {"zh": "可以调的：样本", "en": "What you can change: the sample"},
	"h_no_line": {"zh": "这一刻没有让手的记录", "en": "No giving-way record at that instant"},
}

## The sample and the choice
var sample := P07TrialSkill.S_RACK
var first := "knife"
var second := "sword"
var stamina := 7
## The goal line is open
var goal_open := false
## The last [method P07TrialSkill.attempt] ({} = not fought)
var result: Dictionary = {}
## Hint level shown (0 = none)
var hint_level := 0
## Choices before each change, for [Undo]
var history: Array = []
var sample_keys: Dictionary = {}
var first_keys: Dictionary = {}
var second_keys: Dictionary = {}
var less_key: Button = null
var more_key: Button = null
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
var _grid: GridContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
## A line of the report to bring into view after the refresh (the newest hint)
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at sample [param at]; the control that had focus gets it back on close
static func open(host: Node, at: String = P07TrialSkill.S_RACK) -> P07TrialSkillWindow:
	if host == null:
		return null
	var w := P07TrialSkillWindow.new()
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
	_right = _column(bg, "Fights", REPORT_RECT)
	controls = UiTheme.hbox(10)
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
	_set_sample(at)
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	fight_key.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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


## The scrolling column [param box] sits in
static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


#region actions
## The choice as it stands: {sample, first, second, stamina}
func choice() -> Dictionary:
	return {"sample": sample, "first": first, "second": second, "stamina": stamina}


func _set_sample(at: String) -> void:
	var s := at if at in P07TrialSkill.SAMPLES else P07TrialSkill.S_RACK
	var c: Dictionary = (P07TrialSkill.START[s] as Dictionary).duplicate()
	c["sample"] = s
	_apply(c)
	_changed()


## Move to the choice [param c] ({sample, first, second, stamina}), keeping the old one for [Undo]; the result and the
## hints go. The same choice again changes nothing
func _change_to(c: Dictionary) -> void:
	if _closed or c == choice():
		return
	history.append(choice())
	_apply(c)
	_changed()


func _apply(c: Dictionary) -> void:
	sample = String(c["sample"])
	first = String(c["first"])
	second = String(c["second"])
	stamina = int(c["stamina"])


## The choice changed: the result and the hints no longer belong to it
func _changed() -> void:
	result = {}
	hint_level = 0
	_refresh()


## The sample: its own start (the result and the hints go)
func pick_sample(at: String) -> void:
	if not (at in P07TrialSkill.SAMPLES):
		return
	var c: Dictionary = (P07TrialSkill.START[at] as Dictionary).duplicate()
	c["sample"] = at
	_change_to(c)
	_anchor = sample_keys.get(at, null)


## Who goes first (and gives way); picking the one taking over swaps the two
func pick_first(short: String) -> void:
	if not (short in P07TrialSkill.RACK):
		return
	var c := choice()
	if short == second:
		c["second"] = first
	c["first"] = short
	_change_to(c)
	_anchor = first_keys.get(short, null)


## Who takes the turn; picking the first swaps the two
func pick_second(short: String) -> void:
	if not (short in P07TrialSkill.RACK):
		return
	var c := choice()
	if short == first:
		c["first"] = second
	c["second"] = short
	_change_to(c)
	_anchor = second_keys.get(short, null)


## The starting stamina, one step (inside [constant P07TrialSkill.STAMINA_MIN]..[constant P07TrialSkill.STAMINA_MAX])
func step_stamina(by: int) -> void:
	var c := choice()
	c["stamina"] = clampi(stamina + by, P07TrialSkill.STAMINA_MIN, P07TrialSkill.STAMINA_MAX)
	_change_to(c)
	_anchor = less_key if by < 0 else more_key


## [Try it] / [Hide goal]: the goal line opens or folds away; the choice and the comparison stay, the hints go
func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


## [Fight both]: the same start as is and as chosen
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07TrialSkill.attempt(sample, first, second, stamina)
	hint_level = 0
	_refresh()
	return result


## [Again]: the same choice once more (a fresh pair of fights)
func again() -> Dictionary:
	if _closed or result.is_empty():
		return {}
	return fight()


## [Undo]: the choice before the last change
func undo() -> void:
	if _closed or history.is_empty():
		return
	_apply(history.pop_back())
	_changed()


## [Reset]: the sample's start; nothing to undo
func reset() -> void:
	if _closed:
		return
	history.clear()
	_set_sample(sample)


## [Hint]: one level more (only with the goal open and a result that missed it)
func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialSkill.HINT_MAX)
	_refresh()
	_reveal = _right.get_child(_right.get_child_count() - 1) as Control if _right.get_child_count() > 0 else null


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and bool(result.get("ok", false)) and not bool(result.get("met", false)) \
		and hint_level < P07TrialSkill.HINT_MAX


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	history.clear()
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
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else String.num(v, 2)


static func weapon(short: String) -> String:
	return P07SkillYieldPractice.weapon_name(short)


## The combo's shown name, in brackets
static func combo() -> String:
	var def := SkillMomentum.buff_def()
	return "【%s】" % (Names.of(def) if def != null else String(SkillMomentum.BUFF_ID))


func fact_lines() -> Array[String]:
	var f := P07TrialSkill.facts(sample)
	var out: Array[String] = []
	var readies: Array = []
	for w in f["weapons"]:
		readies.append(int((w as Dictionary)["ready"]))
	for w in f["weapons"]:
		var x := w as Dictionary
		out.append(tx("f_weapon") % [weapon(String(x["short"])), num(int(x["cost"])), P07TrialSkill.secs(int(x["ready"]), readies)])
	out.append(tx("f_regen") % num(int(f["regen"])) if int(f["regen"]) > 0 else tx("f_no_regen"))
	out.append(tx("f_length") % num(int(f["seconds"])))
	out.append(tx("f_carry_all") if bool(f["carry_all"]) else tx("f_carry_two"))
	return out


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


func _text_of(box: Node) -> String:
	var parts: PackedStringArray = []
	if box == null:
		return ""
	for n in box.find_children("*", "Label", true, false):
		parts.append((n as Label).text)
	for n in box.find_children("*", "Button", true, false):
		parts.append((n as Button).text)
	return "\n".join(parts)


## Every time shown with this result, so two that would look the same get the scheduler's step
func times_shown() -> Array:
	var out: Array = []
	if result.is_empty():
		return out
	out.append(int(result.get("at", -1)))
	for key in ["first", "second"]:
		out.append_array((result.get("times", {}) as Dictionary).get(key, []))
	for side in ["base", "trial"]:
		for x in (result.get("turns", {}) as Dictionary).get(side, []):
			out.append(int(x[4]))
	for p in result.get("passes", []):
		out.append(int(p[0]))
	return out


func secs(fp: int) -> String:
	return P07TrialSkill.secs(fp, times_shown())


## One turn of the instant judged, in words
func turn_text(side: String, turn: Array) -> String:
	var who := weapon(P07TrialSkill.short_of(result[side], int(turn[0])))
	match String(turn[1]):
		P07TrialSkill.WHAT_FIRED:
			if String(turn[2]) == "free":
				return tx("t_free") % who
			return tx("t_fired") % [who, num(int(turn[3])), secs(int(turn[4]))]
		P07TrialSkill.WHAT_SKIPPED:
			return tx("t_skipped") % [who, secs(int(turn[4]))]
		P07TrialSkill.WHAT_YIELD:
			return tx("t_yield") % [who, secs(int(turn[4]))]
	return who


## The instant line: judged at, or the two own times when never together
func at_line() -> String:
	if result.is_empty() or not bool(result.get("ok", false)):
		return ""
	if int(result["at"]) >= 0:
		return tx("a_at") % secs(int(result["at"]))
	var tf: Array = result["times"]["first"]
	var ts: Array = result["times"]["second"]
	return tx("a_apart") % [weapon(first_of()), secs(int(tf[0])) if not tf.is_empty() else "—", weapon(second_of()), secs(int(ts[0])) if not ts.is_empty() else "—"]


func first_of() -> String:
	return String((result.get("choice", {}) as Dictionary).get("first", first))


func second_of() -> String:
	return String((result.get("choice", {}) as Dictionary).get("second", second))


## The side-by-side rows: [[row name, as is, as chosen]] ([] when there is no instant)
func table_rows() -> Array:
	if result.is_empty() or int(result.get("at", -1)) < 0:
		return []
	var rows: Array = []
	var turns: Dictionary = result["turns"]
	var cells: Array = [tx("row_turns")]
	for side in ["base", "trial"]:
		var parts: PackedStringArray = []
		for x in turns[side]:
			parts.append(turn_text(side, x))
		cells.append("\n".join(parts))
	rows.append(cells)
	var d: Dictionary = result["diff"]
	rows.append([tx("row_left"), num(int(d["left"][0])), num(int(d["left"][1]))])
	var combo_cells: Array = [combo()]
	for i in 2:
		var c := tx("c_layers") % int(d["combo"][i])
		if int(d["breaks"][i]) > 0:
			c += tx("c_break") % int(d["cleared"][i])
		combo_cells.append(c)
	rows.append(combo_cells)
	rows.append([tx("row_fires"), tx("c_times") % int(d["fires"][0]), tx("c_times") % int(d["fires"][1])])
	return rows


static func _what(t: Dictionary) -> String:
	match String(t.get("what", "")):
		P07TrialSkill.WHAT_FIRED:
			return tx("w_free") if String(t["kind"]) == "free" else tx("w_fired") % num(int(t["paid"]))
		P07TrialSkill.WHAT_SKIPPED:
			return tx("w_skipped")
		P07TrialSkill.WHAT_YIELD:
			return tx("w_yield")
	return tx("w_none")


func change_line() -> String:
	if result.is_empty() or int(result.get("at", -1)) < 0:
		return ""
	var parts: PackedStringArray = []
	for c in result.get("changed", []):
		var x := c as Dictionary
		parts.append(tx("x_item") % [weapon(String(x["short"])), _what(x["base"]), _what(x["trial"])])
	return tx("x_change") % tx("x_sep").join(parts) if not parts.is_empty() else tx("x_same")


func cost_line() -> String:
	if result.is_empty() or int(result.get("at", -1)) < 0 or int(result.get("gave_up", 0)) <= 0:
		return ""
	var d: Dictionary = result["diff"]
	return tx("x_cost") % [weapon(first_of()), num(int(result["gave_up"])), num(int(d["left"][0])), num(int(d["left"][1]))]


## The other instants both were due and it did not give way
func later_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	for p in result.get("passes", []):
		if int(p[0]) != int(result["at"]):
			out.append(tx("x_later") % [secs(int(p[0])), why_text(String(p[1]))])
	return out


## A reason in words
func why_text(why: String) -> String:
	var line: Dictionary = result.get("line", {})
	var have := num(int(line.get("have", 0)))
	match why:
		P07TrialSkill.G_NOT_TOGETHER:
			return tx("g_not_together")
		"third":
			var names: PackedStringArray = []
			for s in P07TrialSkill.others_at(result):
				names.append(weapon(s))
			return tx("g_third") % tx("x_and").join(names)
		"zero_cost":
			return tx("g_zero_cost")
		"short_yielder":
			return tx("g_short_yielder") % [have, weapon(first_of())]
		"short_receiver":
			return tx("g_short_receiver") % [have, weapon(second_of())]
		"both_afford":
			return tx("g_both_afford") % have
		"used":
			return tx("g_used")
		P07TrialSkill.G_MISSED:
			return tx("g_missed") % weapon(second_of())
		P07TrialSkill.G_NOT_SHORT:
			return tx("g_not_short") % weapon(second_of())
		P07TrialSkill.G_KEPT:
			return tx("g_kept") % combo()
		P07TrialSkill.G_BROKE:
			return tx("g_broke") % combo()
		P07TrialSkill.G_EXTRA:
			return tx("g_extra")
		P07TrialSkill.G_CLOSED:
			return tx("g_closed") % ""
	return why


## The goal's verdict (only with the goal open; "" before a fight)
func verdict_line() -> String:
	if result.is_empty() or not bool(result.get("ok", false)):
		return ""
	if not goal_open:
		return tx("v_folded")
	if bool(result["met"]):
		var v: Dictionary = result["verdict"]
		return tx("v_met") % [secs(int(result["at"])), weapon(first_of()), weapon(second_of()), weapon(second_of()), num(int(v["paid"])), combo()]
	var parts: PackedStringArray = []
	var why: Array = result["why"]
	for i in why.size():
		if String(why[i]) == P07TrialSkill.G_CLOSED:
			parts.append(why_text(P07TrialSkill.G_CLOSED))
			break
		parts.append(why_text(String(why[i])))
	return tx("v_miss") % tx("x_sep").join(parts)


## The hints shown (one more line per level)
func hint_lines() -> Array[String]:
	var out: Array[String] = []
	if hint_level <= 0 or result.is_empty():
		return out
	for lv in range(1, hint_level + 1):
		var parts: PackedStringArray = []
		for h in P07TrialSkill.hint(result, lv):
			parts.append(hint_text(h))
		out.append((tx("h_title") % [lv, P07TrialSkill.HINT_MAX]) + tx("h_gap") + tx("h_gap").join(parts))
	return out


func hint_text(h: Dictionary) -> String:
	match String(h["key"]):
		"together":
			return tx("h_together") % [num(int(h["have"])), weapon(first_of()), num(int(h["ny"])), weapon(second_of()), num(int(h["nr"])),
				num(int(h["ny"]) + int(h["nr"])), tx("h_pays") if bool(h["ok"]) else tx("h_short")]
		"times":
			var both := [int(h["first"]), int(h["second"])]
			return tx("h_times") % [weapon(first_of()), P07TrialSkill.secs(int(h["first"]), both), weapon(second_of()), P07TrialSkill.secs(int(h["second"]), both)]
		"third":
			var names: PackedStringArray = []
			for s in h["others"]:
				names.append(weapon(String(s)))
			return tx("h_third") % tx("x_and").join(names)
		"taker":
			return tx("h_taker") % [weapon(String(h["short"])), num(int(h["need"])), num(int(h["have"])), tx("h_can") if bool(h["ok"]) else tx("h_cannot")]
		"first":
			return tx("h_first") % [weapon(String(h["short"])), num(int(h["need"])), num(int(h["have"]))]
		"vary":
			return tx("h_vary_" + String(h["what"]))
		"no_line":
			return tx("h_no_line")
	return String(h["key"])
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	first_keys.clear()
	second_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07TrialSkill.SAMPLES:
		var at := s
		sample_keys[s] = _chip(samples, tx("s_" + s), s == sample, func(): pick_sample(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("f_skill") % combo(), 14, DIM)
	_line_in(_list, tx("r_rule"), 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal") % combo(), 16, GOLD)
	_line_in(_list, tx("g_first"), 17, GOLD)
	var fk := _flow(_list, "First")
	for s in P07TrialSkill.RACK:
		var at := s
		first_keys[s] = _chip(fk, weapon(s), s == first, func(): pick_first(at))
	_line_in(_list, tx("g_second"), 17, GOLD)
	var sk := _flow(_list, "Second")
	for s in P07TrialSkill.RACK:
		var at := s
		second_keys[s] = _chip(sk, weapon(s), s == second, func(): pick_second(at))
	_line_in(_list, tx("g_stamina") % stamina, 17, GOLD)
	var st := _flow(_list, "Stamina")
	less_key = UiTheme.make_stone_button(tx("k_less"), func(): step_stamina(-1))
	more_key = UiTheme.make_stone_button(tx("k_more"), func(): step_stamina(1))
	less_key.disabled = stamina <= P07TrialSkill.STAMINA_MIN
	more_key.disabled = stamina >= P07TrialSkill.STAMINA_MAX
	st.add_child(less_key)
	st.add_child(more_key)
	_line_in(_list, tx("f_borrowed") % combo(), 13, DIM)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	_line_in(_right, at_line(), 16, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(result.get("met", false)) and goal_open else GOLD)
	var rows := table_rows()
	if not rows.is_empty():
		_grid = UiTheme.grid(3, 8)
		_grid.name = "Table"
		_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(_grid)
		for cell in [["", DIM, false], [tx("h_base"), GOLD, true], [tx("h_trial") % [weapon(first_of()), weapon(second_of())], GOLD, true]]:
			_cell(String(cell[0]), cell[1] as Color, 15, bool(cell[2]))
		for r in rows:
			var differ := String(r[1]) != String(r[2])
			_cell(String(r[0]), DIM, 15, false)
			_cell(String(r[1]), INK, 15)
			_cell(String(r[2]), GOLD if differ else INK, 15)
		_line_in(_right, change_line(), 15, INK)
		var cost := cost_line()
		if cost != "":
			_line_in(_right, cost, 15, INK)
	for line in later_lines():
		_line_in(_right, line, 15, DIM)
	for line in hint_lines():
		_line_in(_right, line, 15, INK)


## A table cell; the first column ([param wide] false) keeps a set width, the two fights share the rest
func _cell(text: String, ink: Color, px: int, wide: bool = true) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	label.custom_minimum_size.x = 1.0 if wide else FIRST_COL
	UiTheme.label(label, px, ink)
	label.text = text
	_grid.add_child(label)
	return label


func _refresh_keys() -> void:
	if fight_key == null:
		return
	again_key.disabled = result.is_empty()
	undo_key.disabled = history.is_empty()
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	scroll_of(_right).scroll_vertical = 0     # results start at the top
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := scroll_of(_list)
	if is_instance_valid(_anchor) and _anchor.is_inside_tree():
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
	if is_instance_valid(_reveal) and _reveal.is_inside_tree():
		scroll_of(_right).ensure_control_visible(_reveal)
#endregion
