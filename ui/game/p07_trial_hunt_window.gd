## P07-T01 hunt trial window ("一战削弱两项"). Marked "practice only". Left: the sample (three isolated ledgers, four real
## fights), the foe's armour now and max and its recovery, the main target, the second target (or none) and how long the
## fight goes; [Try it] opens one line of goal and can be folded away at any time, the choices stay. Right, only after
## [Fight]: the same start twice, the original (the main target alone) and the choice, each stage side by side with its
## target and the value before and after, the stage that went another way, what the choice cost against the original,
## and (goal open) whether armour and recovery both really went down, or the gap. [Hint] says one level more per press
## (room first, then what can be changed), never changes a choice. [Again] fights the same choice again, [Undo] takes
## back the last change, [Reset] goes back to the sample's start, [Back] closes and gives the caller its focus back.
## Every change clears the result and the hints. Nothing is saved; no real run, discovery or reward is touched.
class_name P07TrialHuntWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "狩猎 · 一战削弱两项（演练）", "en": "Hunt · weaken two in one fight (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	# samples
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_iso_full": {"zh": "隔离：满甲", "en": "Ledger: full armor"},
	"s_iso_bare": {"zh": "隔离：甲已空", "en": "Ledger: no armor left"},
	"s_iso_fade": {"zh": "隔离：恢复会断", "en": "Ledger: recovery stops"},
	"s_pierce": {"zh": "实战：穿甲锥对带甲弓手", "en": "Fight: piercer vs armored archer"},
	"s_armored": {"zh": "实战：手斧对带甲弓手", "en": "Fight: axe vs armored archer"},
	"s_regen_tempo": {"zh": "实战：会回血的弓手", "en": "Fight: archer who heals"},
	"s_short": {"zh": "实战：一碰就倒的弓手", "en": "Fight: frail archer"},
	"k_iso": {"zh": "隔离账本：只放你每 %s 秒一下、每下 %s 点的有效命中，不算吸收，对手不出手", "en": "Isolated ledger: only your effective hits, one every %s s, %s each; nothing absorbed, the foe never strikes"},
	"k_fade": {"zh": "构造：第 %d 点之前对手的恢复断了", "en": "Constructed: the foe's recovery stops before point %d"},
	"k_real": {"zh": "实战：真实对战，你带%s，对手生命 %s", "en": "Real fight: you carry %s, the foe has %s Health"},
	"w_armor_piercer": {"zh": "穿甲锥", "en": "an armor piercer"},
	"w_hand_axe": {"zh": "手斧", "en": "a hand axe"},
	"f_armor": {"zh": "护甲 %s/%s", "en": "Armor %s/%s"},
	"f_no_armor": {"zh": "没有护甲", "en": "No armor"},
	"f_regen": {"zh": "恢复 %s/秒", "en": "Recovery %s/s"},
	"f_no_regen": {"zh": "不会恢复", "en": "No recovery"},
	"f_rules": {"zh": "会出手", "en": "Attacks"},
	# goal
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：让同一名对手的护甲和恢复，在一场里都真的下降。", "en": "Goal: make the same foe's armor and recovery both really go down in one fight."},
	# choices
	"g_primary": {"zh": "主标（第一档）", "en": "Main target (stage 1)"},
	"g_second": {"zh": "副标（第二档改拆）", "en": "Second target (stage 2 switches)"},
	"k_none": {"zh": "不选", "en": "None"},
	"g_length": {"zh": "交手长度", "en": "Fight length"},
	"l_short": {"zh": "短：%s 秒", "en": "Short: %s s"},
	"l_long": {"zh": "长：%s 秒", "en": "Long: %s s"},
	"t_armor": {"zh": "护甲", "en": "Armor"},
	"t_regen": {"zh": "恢复", "en": "Recovery"},
	"t_tempo": {"zh": "攻击节奏", "en": "Attack tempo"},
	"t_exposed": {"zh": "暴露", "en": "Exposed"},
	"r_rule": {"zh": "第 %d 点：主标削弱 %d%%。第 %d 点：原样加深到 %d%%；选了副标就改为副标削弱 %d%%。", "en": "Point %d: the main target −%d%%. Point %d: the original deepens it to %d%%; with a second target, that one takes −%d%% instead."},
	"r_nothing": {"zh": "什么都拆不了，只能暴露", "en": "Nothing to take apart: Exposed only"},
	# keys
	"k_fight": {"zh": "打一场对照", "en": "Fight"},
	"k_again": {"zh": "原条件重试", "en": "Again"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重置", "en": "Reset"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	# report
	"e_none": {"zh": "还没打：选好主标、副标和交手长度，点【打一场对照】", "en": "Not fought yet: pick the targets and the length, then press Fight"},
	"tag_iso": {"zh": "隔离账本（构造命中）", "en": "Isolated ledger (constructed hits)"},
	"tag_real": {"zh": "实战（真实对战）", "en": "Real fight"},
	"c_stage": {"zh": "档位", "en": "Stage"},
	"c_original": {"zh": "原样 · 只拆%s", "en": "Original · %s only"},
	"c_chosen": {"zh": "所选 · %s", "en": "Chosen · %s"},
	"c_chosen_two": {"zh": "先%s后%s", "en": "%s, then %s"},
	"c_chosen_one": {"zh": "只拆%s", "en": "%s only"},
	"c_s1": {"zh": "第一档", "en": "Stage 1"},
	"c_s2": {"zh": "第二档", "en": "Stage 2"},
	"c_end": {"zh": "结局", "en": "End"},
	"st_cell": {"zh": "%s 秒 %s %s → %s", "en": "%s s %s %s → %s"},
	"st_nothing": {"zh": "（没有可少的）", "en": " (nothing to take)"},
	"st_gone": {"zh": "（副标已不在，照原样）", "en": " (second gone: original)"},
	"st_none": {"zh": "没到", "en": "not reached"},
	"u_regen": {"zh": "%s/秒", "en": "%s/s"},
	"u_tempo": {"zh": "【减速】×%d", "en": "Slow ×%d"},
	"u_exposed": {"zh": "【易伤】×%d", "en": "Vulnerable ×%d"},
	"o_iso": {"zh": "%d 下有效命中", "en": "%d effective hits"},
	"o_foe_down": {"zh": "第 %s 秒对手倒下", "en": "Foe down at %s s"},
	"o_me_down": {"zh": "第 %s 秒你倒下", "en": "You fall at %s s"},
	"o_time": {"zh": "打满 %s 秒", "en": "Full %s s"},
	"sum_original": {"zh": "原样战后：%s", "en": "Original, after: %s"},
	"sum_chosen": {"zh": "所选战后：%s", "en": "Chosen, after: %s"},
	"sum_none": {"zh": "什么都没少", "en": "nothing lost"},
	"c_armor": {"zh": "护甲 −%s", "en": "armor −%s"},
	"c_regen": {"zh": "恢复 −%s/秒", "en": "recovery −%s/s"},
	"c_tempo": {"zh": "【减速】×%d", "en": "Slow ×%d"},
	"c_exposed": {"zh": "【易伤】×%d", "en": "Vulnerable ×%d"},
	"x_change": {"zh": "改变的事件：%s，原样 %s %s → %s，所选 %s %s → %s", "en": "What changed: %s, original %s %s → %s, chosen %s %s → %s"},
	"x_change_missing": {"zh": "改变的事件：%s，原样%s，所选%s", "en": "What changed: %s, original %s, chosen %s"},
	"x_same": {"zh": "两边走法相同", "en": "Both went the same way"},
	"x_cost": {"zh": "代价：%s比原样少削 %s", "en": "Cost: %s lost %s less than the original"},
	"x_cost_none": {"zh": "代价：没有，原样也没削到更多", "en": "Cost: none, the original took no more"},
	"v_met": {"zh": "达成：护甲 −%s，恢复 −%s/秒，同一场里都真的下降了。还可以换一种方案再试。", "en": "Done: armor −%s, recovery −%s/s, both really went down in one fight. You can still try another way."},
	"v_miss": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_no_armor": {"zh": "这名对手没有护甲", "en": "this foe has no armor"},
	"g_no_regen": {"zh": "这名对手不会恢复", "en": "this foe does not recover"},
	"g_no_second": {"zh": "没选副标，两档都落在主标", "en": "no second target, both stages went to the main one"},
	"g_off_goal": {"zh": "主标和副标不是护甲和恢复", "en": "the two targets are not armor and recovery"},
	"g_no_stage": {"zh": "第一档都没到", "en": "not even stage 1 came"},
	"g_short": {"zh": "只到第一档，第二档没到", "en": "only stage 1 came, not stage 2"},
	"g_second_gone": {"zh": "到第二档时副标已经不在，回到主标原增量", "en": "the second target was gone at stage 2, so the main one deepened"},
	"g_empty_armor": {"zh": "落到护甲时护甲已经没有可少的", "en": "armor had nothing left when its stage came"},
	"g_empty_regen": {"zh": "落到恢复时恢复已经没有可少的", "en": "recovery had nothing left when its stage came"},
	"h_title": {"zh": "提示 %d/%d", "en": "Hint %d/%d"},
	"h_room_ok": {"zh": "%s开场 %s，有余量", "en": "%s at the start: %s, room to take"},
	"h_room_empty": {"zh": "%s开场 %s，上限还在但当前没有可少的", "en": "%s at the start: %s, the max is there but nothing is left"},
	"h_room_none": {"zh": "对手没有%s", "en": "The foe has no %s"},
	"h_went": {"zh": "这一战第%s落在%s%s", "en": "This fight: %s went to %s%s"},
	"h_went_empty": {"zh": "，可它没少", "en": ", but it lost nothing"},
	"h_change_length": {"zh": "可以调的：交手长度", "en": "What you can change: the fight length"},
	"h_change_second": {"zh": "可以调的：副标", "en": "What you can change: the second target"},
	"h_change_order": {"zh": "可以调的：主标和副标的先后", "en": "What you can change: which target comes first"},
	"h_change_sample": {"zh": "可以调的：样本", "en": "What you can change: the sample"},
	"h_second_gone": {"zh": "可以调的：让副标早点落下，或换样本", "en": "What you can change: land the second target sooner, or another sample"},
}

## The sample and the choice (secondary "" = none)
var sample := P07TrialHunt.S_FULL
var primary: StringName = &""
var secondary: StringName = &""
var length := P07TrialHunt.L_LONG
## The goal line is open
var goal_open := false
## The last [method P07TrialHunt.attempt] ({} = not fought)
var result: Dictionary = {}
## Hint level shown (0 = none)
var hint_level := 0
## Choices before each change, for [Undo]
var history: Array = []
var sample_keys: Dictionary = {}
var primary_keys: Dictionary = {}
var second_keys: Dictionary = {}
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
## P07-T07 (optional): told once why the window went: [constant EXIT_BACK] = Back or Esc, [constant EXIT_ALL] = its
## own title-bar close. Unset = as before (no Esc key, the title bar closes like Back); [member on_close] still runs
const EXIT_BACK := "back"
const EXIT_ALL := "all"
var on_exit := Callable()
var _exit := EXIT_BACK
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _par: Dictionary = {}
var _facts: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at sample [param at]; the control that had focus gets it back on close
static func open(host: Node, at: String = P07TrialHunt.S_FULL) -> P07TrialHuntWindow:
	if host == null:
		return null
	var w := P07TrialHuntWindow.new()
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
	_par = P07HuntSplit.params()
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
	close_requested.connect(_close_all)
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
func targets() -> Array[StringName]:
	return P07TrialHunt.targets(sample)


func choice() -> Dictionary:
	return {"sample": sample, "primary": primary, "secondary": secondary, "length": length}


## The sample's start: the main target is the original recommendation, no second target, the long fight
func _enter(at: String) -> void:
	sample = at if at in P07TrialHunt.SAMPLES else P07TrialHunt.S_FULL
	_facts = P07TrialHunt.facts(sample)
	primary = P07HuntSplit.recommended(_facts)
	secondary = &""
	length = P07TrialHunt.L_LONG
	_clear_result()
	_refresh()
	_keep_left = 0


func _clear_result() -> void:
	result = {}
	hint_level = 0


## Remember the choice before a change (for [Undo]), then clear the result
func _changing() -> void:
	history.append(choice())
	_clear_result()


func pick_sample(at: String) -> void:
	if _closed or at == sample:
		return
	_changing()
	_enter(at)
	_anchor = sample_keys.get(sample, null)


func pick_primary(m: StringName) -> void:
	if _closed or m == primary or not (m in targets()):
		return
	_changing()
	if m == secondary:
		secondary = primary
	primary = m
	_refresh()
	_anchor = primary_keys.get(m, null)


func pick_secondary(m: StringName) -> void:
	if _closed or m == secondary or m == primary or (m != &"" and not (m in targets())):
		return
	_changing()
	secondary = m
	_refresh()
	_anchor = second_keys.get(m, null)


func pick_length(l: String) -> void:
	if _closed or l == length or not (l in P07TrialHunt.LENGTHS):
		return
	_changing()
	length = l
	_refresh()
	_anchor = length_keys.get(l, null)


## [Try it] / [Hide goal]: the goal line opens or folds; the choice and the result stay
func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	if not goal_open:
		hint_level = 0
	_refresh()
	_anchor = try_key


## [Fight]: the original and the choice on the same start
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07TrialHunt.attempt(sample, primary, secondary, length)
	hint_level = 0
	_refresh()
	return result


## [Again]: the same choice once more
func again() -> Dictionary:
	if _closed or result.is_empty():
		return {}
	return fight()


## [Undo]: the choice before the last change
func undo() -> void:
	if _closed or history.is_empty():
		return
	var c: Dictionary = history.pop_back()
	sample = String(c["sample"])
	_facts = P07TrialHunt.facts(sample)
	primary = StringName(c["primary"])
	secondary = StringName(c["secondary"])
	length = String(c["length"])
	_clear_result()
	_refresh()


## [Reset]: the sample's start, nothing fought, no undo left
func reset() -> void:
	if _closed:
		return
	history.clear()
	_enter(sample)


## [Hint]: one level more (only with the goal open and a missed result)
func hint() -> void:
	if not can_hint():
		return
	hint_level += 1
	_refresh()
	_to_hint = true     # the new hint is at the bottom of the result


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and not bool(result.get("met", false)) and hint_level < P07TrialHunt.HINT_MAX


## P07-T07: the title-bar close ends the whole group when a caller asked for the reason
func _close_all() -> void:
	if not _closed:
		_exit = EXIT_ALL
	close_window()


## P07-T07: Esc = Back, only for a caller that asked for the reason (old callers keep their keys)
func _input(event: InputEvent) -> void:
	if on_exit.is_valid() and not _closed and event.is_action_pressed("ui_cancel"):
		close_window()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	_clear_result()
	history.clear()
	if on_close.is_valid():
		on_close.call()
	if on_exit.is_valid():
		var then := on_exit
		on_exit = Callable()
		then.call(_exit)
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func target_name(m: StringName) -> String:
	return tx("t_" + String(m))


static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return "%.1f" % StatMath.to_float(fp)


func value_of(m: StringName, v: int) -> String:
	match m:
		P07HuntSplit.ARMOR:
			return num(v)
		P07HuntSplit.REGEN:
			return tx("u_regen") % num(v)
		P07HuntSplit.TEMPO:
			return tx("u_tempo") % v
	return tx("u_exposed") % v


func facts_line() -> String:
	var out: PackedStringArray = []
	if int(_facts.get("armor_max", 0)) > 0:
		out.append(tx("f_armor") % [num(int(_facts["armor"])), num(int(_facts["armor_max"]))])
	else:
		out.append(tx("f_no_armor"))
	out.append(tx("f_regen") % num(int(_facts["regen"])) if int(_facts.get("regen", 0)) > 0 else tx("f_no_regen"))
	if int(_facts.get("rules", 0)) > 0:
		out.append(tx("f_rules"))
	return " · ".join(out)


func kind_line() -> String:
	if P07TrialHunt.is_isolated(sample):
		return tx("k_iso") % [num(StatMath.from_float(P07TrialHunt.STEP)), num(StatMath.from_float(P07TrialHunt.HIT))]
	return tx("k_real") % [tx("w_" + String(P07TrialHunt.my_weapon(sample))), num(StatMath.from_float(P07TrialHunt.foe_hp(sample)))]


func _sep() -> String:
	return "，" if UiText.lang == "zh" else ", "


## One stage of a run as a cell
func stage_cell(r: Dictionary, stage: int) -> String:
	var s := P07TrialHunt.stage_of(r, stage)
	if s.is_empty():
		return tx("st_none")
	var m := StringName(String(s["target"]))
	var line := tx("st_cell") % [secs(int(s["t"])), target_name(m), value_of(m, int(s["from"])), value_of(m, int(s["to"]))]
	if not bool(s["real"]):
		line += tx("st_nothing")
	if String(s["why"]) == P07HuntSplit.W_GONE:
		line += tx("st_gone")
	return line


func end_cell(r: Dictionary) -> String:
	if bool(r.get("isolated", false)):
		return tx("o_iso") % int(r.get("points", 0))
	match int(r.get("winner", -1)):
		0:
			return tx("o_foe_down") % secs(int(r["end"]))
		1:
			return tx("o_me_down") % secs(int(r["end"]))
	return tx("o_time") % secs(int(r["end"]))


## Each target that really lost something, apart, never added up
func lost_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for m in HuntDismantle.MARKS:
		var n := P07TrialHunt.lost(r, m)
		if n <= 0:
			continue
		match m:
			P07HuntSplit.ARMOR:
				parts.append(tx("c_armor") % num(n))
			P07HuntSplit.REGEN:
				parts.append(tx("c_regen") % num(n))
			P07HuntSplit.TEMPO:
				parts.append(tx("c_tempo") % n)
			P07HuntSplit.EXPOSED:
				parts.append(tx("c_exposed") % n)
	return _sep().join(parts) if not parts.is_empty() else tx("sum_none")


func chosen_head(r: Dictionary) -> String:
	var p: Dictionary = r.get("plan", {})
	var a := target_name(StringName(String(p.get("primary", ""))))
	if bool(p.get("split", false)):
		return tx("c_chosen") % (tx("c_chosen_two") % [a, target_name(StringName(String(p["secondary"])))])
	return tx("c_chosen") % (tx("c_chosen_one") % a)


## The stages that went another way
func change_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for raw in a.get("changed", []):
		var c := raw as Dictionary
		var st := tx("c_s%d" % int(c["stage"]))
		var o: Dictionary = c["original"]
		var n: Dictionary = c["chosen"]
		if o.is_empty() or n.is_empty():
			out.append(tx("x_change_missing") % [st, tx("st_none") if o.is_empty() else target_name(StringName(String(o["target"]))),
				tx("st_none") if n.is_empty() else target_name(StringName(String(n["target"])))])
			continue
		var om := StringName(String(o["target"]))
		var nm := StringName(String(n["target"]))
		out.append(tx("x_change") % [st, target_name(om), value_of(om, int(o["from"])), value_of(om, int(o["to"])), target_name(nm), value_of(nm, int(n["from"])),
			value_of(nm, int(n["to"]))])
	if out.is_empty():
		out.append(tx("x_same"))
	return out


## What the choice gave up against the original: each target the original took more of
func cost_line(a: Dictionary) -> String:
	var parts: PackedStringArray = []
	var by: Dictionary = a.get("lost", {})
	for m in HuntDismantle.MARKS:
		if not by.has(String(m)):
			continue
		var pair: Array = by[String(m)]
		var less := int(pair[0]) - int(pair[1])
		if less <= 0:
			continue
		var amount := num(less) if m == P07HuntSplit.ARMOR else (tx("u_regen") % num(less) if m == P07HuntSplit.REGEN else str(less))
		parts.append(tx("x_cost") % [target_name(m), amount])
	return _sep().join(parts) if not parts.is_empty() else tx("x_cost_none")


func verdict_line(a: Dictionary) -> String:
	if bool(a.get("met", false)):
		var r: Dictionary = a["chosen"]
		return tx("v_met") % [num(P07TrialHunt.lost(r, P07HuntSplit.ARMOR)), num(P07TrialHunt.lost(r, P07HuntSplit.REGEN))]
	var parts: PackedStringArray = []
	for g in a.get("gaps", []):
		parts.append(tx("g_" + String(g)))
	return tx("v_miss") % _sep().join(parts)


func hint_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for level in range(1, hint_level + 1):
		for raw in P07TrialHunt.hint(a, level):
			var h := raw as Dictionary
			var key := String(h["key"])
			match key:
				"room_ok", "room_empty":
					var m := StringName(String(h["target"]))
					var v := (tx("f_armor") % [num(int(h["now"])), num(int(h["max"]))]) if m == P07HuntSplit.ARMOR else value_of(m, int(h["now"]))
					out.append(tx("h_" + key) % [target_name(m), v])
				"room_none":
					out.append(tx("h_room_none") % target_name(StringName(String(h["target"]))))
				"went":
					out.append(tx("h_went") % [tx("c_s%d" % int(h["stage"])), target_name(StringName(String(h["target"]))), "" if bool(h["real"]) else tx("h_went_empty")])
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
	primary_keys.clear()
	second_keys.clear()
	length_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var row := _flow(_list, "Samples")
	for s in P07TrialHunt.SAMPLES:
		var at := s
		sample_keys[s] = _chip(row, tx("s_" + s), s == sample, func(): pick_sample(at))
	_line_in(_list, facts_line(), 16, INK)
	_line_in(_list, kind_line(), 14, DIM)
	if sample == P07TrialHunt.S_FADE:
		_line_in(_list, tx("k_fade") % P07TrialHunt.FADE_AT, 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal"), 16, GOLD)
	var ts := targets()
	_line_in(_list, tx("g_primary"), 17, GOLD)
	var a := _flow(_list, "Primary")
	if ts.is_empty():
		_line_in(_list, tx("r_nothing"), 14, DIM)
	for m in ts:
		var mark := m
		primary_keys[m] = _chip(a, target_name(m), primary == m, func(): pick_primary(mark))
	_line_in(_list, tx("g_second"), 17, GOLD)
	var b := _flow(_list, "Second")
	second_keys[&""] = _chip(b, tx("k_none"), secondary == &"", func(): pick_secondary(&""))
	for m in ts:
		if m == primary:
			continue
		var mark := m
		second_keys[m] = _chip(b, target_name(m), secondary == m, func(): pick_secondary(mark))
	_line_in(_list, tx("g_length"), 17, GOLD)
	var c := _flow(_list, "Length")
	for l in P07TrialHunt.LENGTHS:
		var at := l
		length_keys[l] = _chip(c, tx("l_" + l) % num(StatMath.from_float(float(P07TrialHunt.SECONDS[l]))), length == l, func(): pick_length(at))
	_line_in(_list, tx("r_rule") % [int(_par["stage1"]), int(_par["weaken1"]), int(_par["stage2"]), int(_par["weaken2"]), int(_par["weaken1"])], 14, DIM)


func _grid_cell(grid: GridContainer, text: String, ink: Color, px: int = 15) -> Label:
	var label := _line_in(grid, text, px, ink)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _refresh_right() -> void:
	_clear(_right)
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	var one: Dictionary = result["original"]
	var two: Dictionary = result["chosen"]
	_line_in(_right, tx("tag_iso") if bool(result["isolated"]) else tx("tag_real"), 15, DIM)
	var grid := GridContainer.new()
	grid.name = "Side"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(grid)
	_grid_cell(grid, tx("c_stage"), GOLD)
	_grid_cell(grid, tx("c_original") % target_name(StringName(String(one["plan"].get("primary", "")))), GOLD)
	_grid_cell(grid, chosen_head(two), GOLD)
	for stage in [1, 2]:
		_grid_cell(grid, tx("c_s%d" % stage), INK)
		_grid_cell(grid, stage_cell(one, stage), INK)
		_grid_cell(grid, stage_cell(two, stage), INK)
	_grid_cell(grid, tx("c_end"), INK)
	_grid_cell(grid, end_cell(one), DIM)
	_grid_cell(grid, end_cell(two), DIM)
	_line_in(_right, tx("sum_original") % lost_text(one), 16, INK)
	_line_in(_right, tx("sum_chosen") % lost_text(two), 16, GOLD)
	for line in change_lines(result):
		_line_in(_right, line, 15, INK)
	_line_in(_right, cost_line(result), 15, DIM)
	if not goal_open:
		return
	_line_in(_right, verdict_line(result), 16, GOOD if bool(result["met"]) else GOLD)
	if hint_level > 0:
		_line_in(_right, tx("h_title") % [hint_level, P07TrialHunt.HINT_MAX], 15, GOLD)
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
