## P07-T26 Andreus window ("偷袭削血还是抢先命中"). Marked "practice only", fixed numbers. Left: the scene (the main run
## and the A2 comparisons), what is known (one Wait carried, a foe of 200 life, straight A → E, no marks or probe, the
## ambush is no own hit, the foe's plain blow takes roll 99, time in tenths of a second), the ambush pick (plain /
## rush), the guess for who acts first, [Next] / [Reveal all] / [Send again], and [Try it] to open the goal. Right: the
## original column (plain) and the player's column event by event in time order from the receipts (the ambush cut, both
## first acts, every Wait receipt), each column with its first acts and its Wait extra in their own lines, the two
## columns side by side, the guess against who really went first, then (goal open) met or what is missing; an A2 scene
## shows a comparison instead. [Hint] adds one level. [Retry], [Undo], [Back] (focus goes back to the opener).
class_name P07TrialInitiativeWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 偷袭削血还是抢先命中（演练）", "en": "Andreus · a deeper ambush cut or the first hit (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 固定数值", "en": "Practice only · no score or reward · fixed numbers"},
	"g_scene": {"zh": "题目", "en": "Scene"},
	"sc_main": {"zh": "原题", "en": "Main"},
	"sc_miss": {"zh": "首击落空", "en": "First hit misses"},
	"sc_dodged": {"zh": "敌先出手被闪过", "en": "Foe first, dodged"},
	"sc_dot": {"zh": "只受持续伤害", "en": "Only damage over time"},
	"sc_extra": {"zh": "追加与反击", "en": "Extra and counter"},
	"sc_early": {"zh": "己方起手改为 1.0 秒", "en": "My start at 1.0 s"},
	"sc_tie_foe": {"zh": "同刻并列 · 敌方先输入", "en": "Tie · foe's input first"},
	"sc_tie_me": {"zh": "同刻并列 · 我方先输入", "en": "Tie · my input first"},
	"known": {"zh": "已知：安德烈乌斯带一份乘机，遇到 %s 生命的敌人，走 A → E 直达，没有暗记和探头。偷袭不算自主命中；敌方普通出手抽样固定 %s。时间按十分之一秒排序，同刻的两种输入顺序只作对照，不代表正式战斗的规则。",
		"en": "Known: Andreus carries one Wait and meets a foe of %s life, straight A → E, no marks and no probe. The ambush is not an own hit; the foe's plain blow takes roll %s. Time is sorted in tenths of a second; the two input orders of a tie are only compared and are not the real fight's rule."},
	"g_pick": {"zh": "选一套偷袭", "en": "Pick an ambush"},
	"pick_plain": {"zh": "普通偷袭（原样）", "en": "Plain ambush (original)"},
	"pick_rush": {"zh": "带抢先一步的偷袭", "en": "Ambush with Rush"},
	"g_guess": {"zh": "先猜谁先出手", "en": "First guess who acts first"},
	"guess_me": {"zh": "我先出手", "en": "Me first"},
	"guess_foe": {"zh": "敌人先出手", "en": "Foe first"},
	"k_step": {"zh": "下一步", "en": "Next"},
	"k_all": {"zh": "全部揭晓", "en": "Reveal all"},
	"k_resend": {"zh": "重发上一事件", "en": "Send again"},
	"need_pick": {"zh": "先选一套偷袭。", "en": "Pick an ambush first."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：在敌人首次出手前自主命中，拿到乘机 8 点。", "en": "Goal: land an own hit before the foe's first act and take Wait's 8."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_shown": {"zh": "已揭晓 %s / %s", "en": "Shown %s / %s"},
	"r_orig": {"zh": "原样（普通偷袭）：", "en": "Original (plain ambush):"},
	"r_mine_plain": {"zh": "你的选择（普通偷袭）：", "en": "Your pick (plain ambush):"},
	"r_mine_rush": {"zh": "你的选择（抢先一步）：", "en": "Your pick (Rush):"},
	"l_raid": {"zh": "%s 秒 偷袭：削 %s%%，敌人剩 %s（不算自主命中）", "en": "%s s ambush: cuts %s%%, %s life left (not an own hit)"},
	"l_hit_early": {"zh": "%s 秒 自主命中：敌方还没出手，乘机 +%s", "en": "%s s own hit: the foe has not acted, Wait +%s"},
	"l_hit_late": {"zh": "%s 秒 自主命中：敌方已出手，乘机 +%s", "en": "%s s own hit: the foe has acted, Wait +%s"},
	"l_hit_done": {"zh": "%s 秒 自主命中：乘机已用过，+0", "en": "%s s own hit: Wait already used, +0"},
	"l_miss": {"zh": "%s 秒 自主落空：乘机不消耗", "en": "%s s own miss: Wait not used"},
	"l_extra": {"zh": "%s 秒 追加命中：不消耗乘机", "en": "%s s extra hit: Wait not used"},
	"l_counter": {"zh": "%s 秒 反击：不消耗乘机", "en": "%s s counter: Wait not used"},
	"l_blow": {"zh": "%s 秒 敌方出手：抽样 %s 没闪过", "en": "%s s foe acts: roll %s, not dodged"},
	"l_blow_dodged": {"zh": "%s 秒 敌方出手：抽样 %s 闪过（仍算敌方出手）", "en": "%s s foe acts: roll %s, dodged (still the foe's act)"},
	"l_dot": {"zh": "%s 秒 敌方只受持续伤害：还没自主出手", "en": "%s s the foe only takes damage over time: no act of its own yet"},
	"l_replay": {"zh": "%s 秒 重发：回到第一次结果，不再结算", "en": "%s s sent again: the first result back, nothing settled again"},
	"r_first": {"zh": "预计首动：我 %s 秒 · 敌 %s 秒（%s）", "en": "Expected first acts: me %s s · foe %s s (%s)"},
	"r_actual": {"zh": "实际首动：我 %s · 敌 %s", "en": "Actual first acts: me %s · foe %s"},
	"r_actual_who": {"zh": "（%s）", "en": " (%s)"},
	"at_sec": {"zh": "%s 秒", "en": "%s s"},
	"not_yet": {"zh": "未到", "en": "not yet"},
	"no_act": {"zh": "未自主出手", "en": "has not acted"},
	"lead_me": {"zh": "我早 %s 秒", "en": "me %s s earlier"},
	"lead_foe": {"zh": "敌早 %s 秒", "en": "foe %s s earlier"},
	"lead_tie": {"zh": "同刻", "en": "same moment"},
	"r_wait": {"zh": "乘机加伤：%s，合计 +%s", "en": "Wait extra: %s, +%s in all"},
	"r_wait_none": {"zh": "乘机加伤：还没有自主命中", "en": "Wait extra: no own hit yet"},
	"r_diff": {"zh": "两栏对照：偷袭少削 %s 生命 · 预计首动差多 %s 秒 · 乘机多 %s", "en": "Side by side: the ambush cuts %s less · %s s more expected lead · Wait %s more"},
	"r_guess": {"zh": "你猜%s，实际%s：%s（不影响判定）", "en": "You guessed %s, it was %s: %s (not judged)"},
	"r_guess_wait": {"zh": "你猜%s，揭晓后对照", "en": "You guessed %s; compared once shown"},
	"who_me": {"zh": "我先出手", "en": "me first"},
	"who_foe": {"zh": "敌人先出手", "en": "foe first"},
	"right": {"zh": "猜对了", "en": "right"},
	"wrong": {"zh": "没猜中", "en": "not this time"},
	"v_met": {"zh": "达成：%s 秒自主命中，早于敌方 %s 秒出手，拿到乘机 8。", "en": "Met: own hit at %s s before the foe's act at %s s, Wait's 8 taken."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_show": {"zh": "还没全部揭晓", "en": "not all shown"},
	"g_order": {"zh": "敌方 %s 秒先出手了", "en": "the foe acted first at %s s"},
	"g_wait": {"zh": "首次命中乘机只有 +%s", "en": "the first hit's Wait is only +%s"},
	"r_compare": {"zh": "对照（不判题）：原样 乘机 +%s；你的 乘机 +%s。", "en": "Compared (no verdict): original Wait +%s; yours Wait +%s."},
	"r_bad": {"zh": "做不到", "en": "Not possible"},
	"r_no_pick": {"zh": "先选一套偷袭", "en": "Pick an ambush first"},
	"r_all_shown": {"zh": "都揭晓了", "en": "All shown"},
	"r_none_shown": {"zh": "还没有可重发的事件", "en": "Nothing to send again"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_who": {"zh": "谁先出手？预计敌方首动 %s 秒，你 %s 秒。", "en": "Who acts first? Expected: the foe at %s s, you at %s s."},
	"h_rush": {"zh": "抢先一步让你早 %s 秒：%s 秒 → %s 秒，敌方仍是 %s 秒。", "en": "Rush makes you %s s earlier: %s s → %s s; the foe stays at %s s."},
}

var trial: Dictionary = {}
var message := ""
var scene_keys: Dictionary = {}
var pick_keys: Dictionary = {}
var guess_keys: Dictionary = {}
var step_key: Button = null
var all_key: Button = null
var resend_key: Button = null
var try_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _res: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _focus_name := ""


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, scene := T.SC_MAIN, room := Vector2.ZERO) -> P07TrialInitiativeWindow:
	if host == null:
		return null
	var w := P07TrialInitiativeWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(scene)
	return w


func start(scene: String) -> void:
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
	var badge := Label.new()
	badge.position = Vector2(26, 12)
	badge.size = Vector2(1128, 36)
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(badge, 18, GOLD)
	badge.text = tx("badge")
	bg.add_child(badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [retry_key, undo_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	window_input.connect(_handle)
	trial = T.fresh(scene)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	if _room.x > 0.0:
		available.x = minf(available.x, _room.x)
	if _room.y > 0.0:
		available.y = minf(available.y, _room.y)
	var f := minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)
	if _room != Vector2.ZERO and f < 1.0:
		# a capped room: scale the panel itself (an embedded window's own content scale was seen not to shrink its
		# drawing under xvfb, which then got cut off)
		content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		stone.set_anchors_preset(Control.PRESET_TOP_LEFT)
		stone.size = Vector2(DESIGN)
		stone.scale = Vector2(f, f)
	var px := Vector2i(Vector2(DESIGN) * f)
	popup_centered(px)
	size = px     # headless, an embedded window was seen left at 1 x 1 after a popup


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
## Apply a core op: on a refusal the trial stays and the reason shows. [param focus] names the key to take the
## keyboard after the rebuild ("scene:<k>", "pick:<n>", "guess:<n>", "step", "all", "resend", "try")
func _apply(r: Dictionary, focus := "") -> bool:
	if _closed:
		return false
	if bool(r["ok"]):
		trial = r["trial"]
		message = ""
	else:
		message = reason(String(r["why"]))
	_focus_name = focus
	_refresh()
	return bool(r["ok"])


func _usable(k: Variant) -> Control:
	var b := k as Button
	return b if b != null and not b.disabled else null


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	var fallback: Control = _usable(resend_key) if _usable(resend_key) != null else try_key
	match parts[0]:
		"scene":
			return scene_keys.get(parts[1], null)
		"pick":
			return pick_keys.get(parts[1], null)
		"guess":
			return guess_keys.get(parts[1], null)
		"step":
			return _usable(step_key) if _usable(step_key) != null else fallback
		"all", "resend":
			return fallback
		"try":
			return try_key
	return null


func set_scene(key: String) -> bool:
	if key == String(trial["scene"]):
		return false
	return _apply(T.switch_scene(trial, key), "scene:" + key)


func set_pick(which: String) -> bool:
	return _apply(T.pick(trial, which), "pick:" + which)


func set_guess(who: String) -> bool:
	return _apply(T.guess(trial, who), "guess:" + who)


func next_step() -> bool:
	return _apply(T.step(trial), "step")


func reveal_all() -> bool:
	return _apply(T.reveal_all(trial), "all")


func resend() -> bool:
	return _apply(T.resend(trial), "resend")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "step")


func toggle_goal() -> void:
	_apply(T.show_goal(trial, not bool(trial["goal"])), "try")


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_hint = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return String(_res.get("state", "")) != T.ST_MET


func close_window() -> void:
	if _closed:
		return
	_closed = true
	trial = {}
	if on_close.is_valid():
		on_close.call()
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed


func _handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_window()
		set_input_as_handled()
#endregion


#region texts
static func reason(why: String) -> String:
	var key := "r_" + why
	return tx(key) if TEXT.has(key) else why


## Tenths of a second as "0.9"
static func sec(tenths: int) -> String:
	return "%.1f" % (float(tenths) / 10.0)


func result() -> Dictionary:
	return _res


## The receipt lines of one column, in time order
func side_lines(sd: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line in sd["lines"]:
		var at := sec(int(line["t"]))
		var text := ""
		if bool(line["replay"]):
			text = tx("l_replay") % at
		else:
			match String(line["side"]):
				"raid":
					text = tx("l_raid") % [at, str(int(sd["pct"])), str(int(line["left"]))]
				"me":
					match String(line["kind"]):
						D.M_COUNTER:
							text = tx("l_counter") % at
						D.M_EXTRA:
							text = tx("l_extra") % at
						_:
							if not bool(line["hit"]):
								text = tx("l_miss") % at
							elif int(line["wait"]) == 0:
								text = tx("l_hit_done") % at
							elif int(line["wait"]) == D.WAIT_EARLY:
								text = tx("l_hit_early") % [at, str(int(line["wait"]))]
							else:
								text = tx("l_hit_late") % [at, str(int(line["wait"]))]
				"foe":
					if String(line["kind"]) == D.F_DOT:
						text = tx("l_dot") % at
					elif bool(line["dodged"]):
						text = tx("l_blow_dodged") % [at, str(int(line["roll"]))]
					else:
						text = tx("l_blow") % [at, str(int(line["roll"]))]
		out.append(text)
	return out


## The first acts of a column: both fixed times and who leads
func first_line(sd: Dictionary) -> String:
	var lead := int(sd["lead"])
	var who := tx("lead_tie")
	if lead > 0:
		who = tx("lead_me") % sec(lead)
	elif lead < 0:
		who = tx("lead_foe") % sec(-lead)
	return tx("r_first") % [sec(int(sd["me_at"])), sec(int(sd["foe_at"])), who]


## QA-Faithless-Scout T26 (Codex clock-26, A): the first own acts actually shown so far. Damage over time is not an act;
## a side not shown yet reads "not yet", and once every event is shown a side that never acted reads "has not acted".
## The lead in brackets only when both acted (same moment = tie) or one acted and the other never did
func actual_line(sd: Dictionary) -> String:
	var all_shown := int(sd["shown"]) >= int(sd["count"])
	var me := int(sd["first_me"])
	var fo := int(sd["first_foe"])
	var part := func(t: int) -> String:
		if t >= 0:
			return tx("at_sec") % sec(t)
		return tx("no_act") if all_shown else tx("not_yet")
	var line := tx("r_actual") % [part.call(me), part.call(fo)]
	var who := ""
	if me >= 0 and fo >= 0:
		who = tx("lead_tie") if me == fo else (tx("lead_me") % sec(fo - me) if me < fo else tx("lead_foe") % sec(me - fo))
	elif all_shown and me >= 0:
		who = tx("who_me")
	elif all_shown and fo >= 0:
		who = tx("who_foe")
	return line + (tx("r_actual_who") % who if who != "" else "")


## Wait's extra of a column, apart from the first acts
func wait_line(sd: Dictionary) -> String:
	if (sd["waits"] as Array).is_empty():
		return tx("r_wait_none")
	var parts := PackedStringArray((sd["waits"] as Array).map(func(x): return "+%d" % int(x)))
	return tx("r_wait") % [" / ".join(parts), str(int(sd["wait_total"]))]


func diff_line() -> String:
	var d: Dictionary = _res["diff"]
	return tx("r_diff") % [str(int(d["left"])), sec(int(d["lead"])), str(int(d["wait"]))]


func guess_line() -> String:
	var g := String(_res["guess"])
	if g == "":
		return ""
	var mine: Dictionary = _res["mine"]
	if mine.is_empty() or (int(mine["first_me"]) < 0 and int(mine["first_foe"]) < 0):
		return tx("r_guess_wait") % tx("who_" + g)
	var f := String(_res["first"])
	return tx("r_guess") % [tx("who_" + g), tx("who_" + f), tx("right") if bool(_res["guess_right"]) else tx("wrong")]


func verdict_line() -> String:
	var mine: Dictionary = _res["mine"]
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % [sec(int(mine["first_me"])), sec(int(mine["foe_at"]))]
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_SHOW:
				parts.append(tx("g_show"))
			T.G_ORDER:
				parts.append(tx("g_order") % sec(int(mine["first_foe"])))
			T.G_WAIT:
				parts.append(tx("g_wait") % str(maxi(0, int(mine["first_wait"]))))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	return tx("r_compare") % [str(int(_res["original"]["wait_total"])), str(int(_res["mine"]["wait_total"]))]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_who":
				out.append(tx(key) % [sec(int(a[0])), sec(int(a[1]))])
			"h_rush":
				out.append(tx(key) % [sec(int(a[0])), sec(int(a[1])), sec(int(a[2])), sec(int(a[3]))])
			_:
				out.append(tx(key))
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
	b.focus_mode = Control.FOCUS_ALL     # chips here take the keyboard too
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _key(text: String, cb: Callable, primary := false) -> Button:
	return UiTheme.make_stone_button(text, cb, primary)


func _refresh_list() -> void:
	_clear(_list)
	scene_keys.clear()
	pick_keys.clear()
	guess_keys.clear()
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var sr := _flow(_list, "Scenes")
	for k in T.SCENES:
		var at := k
		scene_keys[at] = _chip(sr, tx("sc_" + at), at == String(trial["scene"]), func(): set_scene(at))
	_line_in(_list, tx("known") % [str(T.FOE_HP), str(T.ROLL)], 15, INK)
	_line_in(_list, tx("g_pick"), 17, GOLD)
	var pr := _flow(_list, "Picks")
	for p in T.PICKS:
		var at := p
		pick_keys[at] = _chip(pr, tx("pick_" + at), at == String(trial["pick"]), func(): set_pick(at))
	_line_in(_list, tx("g_guess"), 17, GOLD)
	var gr := _flow(_list, "Guess")
	for g in T.GUESSES:
		var at := g
		guess_keys[at] = _chip(gr, tx("guess_" + at), at == String(trial["guess"]), func(): set_guess(at))
	var rr := _flow(_list, "Reveal")
	var picked := String(trial["pick"]) != ""
	var left := int(_res["shown"]) < int(_res["count"])
	step_key = _key(tx("k_step"), next_step, true)
	step_key.disabled = not picked or not left
	all_key = _key(tx("k_all"), reveal_all)
	all_key.disabled = not picked or not left
	resend_key = _key(tx("k_resend"), resend)
	resend_key.disabled = int(_res["shown"]) == 0
	for k in [step_key, all_key, resend_key]:
		rr.add_child(k)
	if not picked:
		_line_in(_list, tx("need_pick"), 15, DIM)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	tr_row.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _column_out(title_key: String, sd: Dictionary, ink: Color) -> void:
	_line_in(_right, tx(title_key), 16, GOLD)
	for line in side_lines(sd):
		_line_in(_right, line, 15, ink)
	_line_in(_right, first_line(sd), 15, ink)
	_line_in(_right, actual_line(sd), 15, ink)
	_line_in(_right, wait_line(sd), 15, ink)


func _refresh_right() -> void:
	_clear(_right)
	_line_in(_right, tx("r_shown") % [str(int(_res["shown"])), str(int(_res["count"]))], 15, DIM)
	_column_out("r_orig", _res["original"], DIM)
	var m: Dictionary = _res["mine"]
	if not m.is_empty():
		_column_out("r_mine_" + String(m["pick"]), m, INK)
		if int(_res["shown"]) >= int(_res["count"]):
			_line_in(_right, diff_line(), 15, INK)
	var gl := guess_line()
	if gl != "":
		_line_in(_right, gl, 15, DIM)
	if String(_res["state"]) == T.ST_COMPARE and int(_res["shown"]) >= int(_res["count"]):
		_line_in(_right, compare_line(), 16, GOLD)
	elif bool(trial["goal"]) and String(_res["state"]) in [T.ST_MET, T.ST_NOT_YET]:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty() and String(trial["pick"]) == ""
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
		return
	_res = T.result(trial)
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_to_hint = false
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_anchor = _msg_label if _msg_label != null else _key_of(_focus_name)
	var f := _key_of(_focus_name)
	if f != null and f.is_inside_tree() and f.focus_mode != Control.FOCUS_NONE:
		f.grab_focus()
	_follow = 6
	set_process(true)


## The key that has the keyboard now (inside this window)
func focused() -> Control:
	return gui_get_focus_owner()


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
