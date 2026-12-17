## P07-T23 Andreus window ("挡住第一击，让先手准备再加一次"). Marked "practice only", fixed events. Left: the scene (the
## main run and the A2 comparisons), what is known (Head Start and one Seeing Through held, the fixed acts, insight is a
## given pre-fight state, the blow is what is left after the original defence, sample roll 99), the start sample
## (insight 1 / 2), the guess for the second hit's extra damage, [Next] / [Reveal all] / [Send again], and [Try it] to
## open the goal. Right: the event run, then the original copy (insight 1) and the player's copy event by event from
## the receipts (Head Start count and gain, the blow, Seeing Through's block, the real loss), the guess against the real
## second gain, then (goal open) met or what is missing; an A2 scene shows a comparison instead. [Hint] adds one level.
## [Retry], [Undo], [Back] (focus goes back to the opener).
class_name P07TrialHeadstartWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_headstart.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 挡住第一击，让先手准备再加一次（演练）", "en": "Andreus · block the first blow, let Head Start add once more (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 固定事件", "en": "Practice only · no score or reward · fixed events"},
	"g_scene": {"zh": "题目", "en": "Scene"},
	"sc_main": {"zh": "原题", "en": "Main"},
	"sc_self_loss": {"zh": "中途自损", "en": "Self loss"},
	"sc_prefix": {"zh": "开局先损", "en": "Lost first"},
	"sc_zero": {"zh": "原防御全挡", "en": "Fully held"},
	"sc_counter": {"zh": "换成反击", "en": "A counter"},
	"sc_miss": {"zh": "自主落空", "en": "A miss"},
	"sc_multi": {"zh": "三段命中", "en": "Three segments"},
	"sc_tail": {"zh": "再来一击", "en": "One more blow"},
	"known": {"zh": "已知：安德烈乌斯持先手准备和一份识破，固定出手如右栏。洞察是给定的战前状态，战中不切换，也不代表免费侦察。来袭的数是原防御之后还要扣的生命，抽样固定 %s（不会概率闪避）。",
		"en": "Known: Andreus holds Head Start and one Seeing Through; the fixed acts are on the right. Insight is a given pre-fight state, never switched mid-fight and not a free scouting. A blow's number is the life still to lose after the original defence; the sample roll is %s (no chance dodge)."},
	"g_pick": {"zh": "开场样本", "en": "Start sample"},
	"pick": {"zh": "洞察 %s 层", "en": "Insight %s"},
	"pick_orig": {"zh": "洞察 %s 层（原样）", "en": "Insight %s (original)"},
	"g_guess": {"zh": "先猜第二次命中的额外伤害", "en": "First guess the second hit's extra damage"},
	"guess": {"zh": "+%s 伤害", "en": "+%s"},
	"k_step": {"zh": "下一步", "en": "Next"},
	"k_all": {"zh": "全部揭晓", "en": "Reveal all"},
	"k_resend": {"zh": "重发上一事件", "en": "Send again"},
	"need_pick": {"zh": "先选开场样本。", "en": "Pick a start sample first."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：识破挡下这次来袭，生命无损，两次自主命中分别加 3 和 6。", "en": "Goal: Seeing Through stops this blow, no life is lost, and the two own hits add 3 and 6."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_run": {"zh": "出手顺序：%s", "en": "The acts: %s"},
	"run_hit": {"zh": "%s 自主命中", "en": "%s own hit"},
	"run_hit3": {"zh": "%s 自主三段命中", "en": "%s own three-segment hit"},
	"run_miss": {"zh": "%s 自主落空", "en": "%s own miss"},
	"run_counter": {"zh": "%s 反击", "en": "%s counter"},
	"run_blow": {"zh": "%s 敌方直接出手 %s", "en": "%s foe's direct blow %s"},
	"run_self": {"zh": "%s 自损 %s", "en": "%s self loss %s"},
	"r_shown": {"zh": "已揭晓 %s / %s", "en": "Shown %s / %s"},
	"r_col": {"zh": "%s：", "en": "%s:"},
	"r_orig": {"zh": "原样（洞察 %s）", "en": "Original (insight %s)"},
	"r_mine": {"zh": "你的副本（洞察 %s）", "en": "Your copy (insight %s)"},
	"l_hit": {"zh": "%s 自主命中：先手第 %s 次 +%s", "en": "%s own hit: Head Start no. %s +%s"},
	"l_hit_over": {"zh": "%s 自主命中：先手已结束 +0", "en": "%s own hit: Head Start over, +0"},
	"l_segments": {"zh": "（%s 段，只记一次）", "en": " (%s segments, counted once)"},
	"l_miss": {"zh": "%s 自主落空：不计次", "en": "%s own miss: not counted"},
	"l_counter": {"zh": "%s 反击：不计次", "en": "%s counter: not counted"},
	"l_blow": {"zh": "%s 来袭 %s，抽样 %s 没闪过，识破挡 %s，实掉 %s", "en": "%s blow %s, roll %s not dodged, Seeing Through stops %s, %s lost"},
	"l_blow_held": {"zh": "%s 来袭 0（原防御已全挡），识破没用上", "en": "%s blow 0 (fully held by the original defence), Seeing Through unused"},
	"l_blow_spent": {"zh": "%s 来袭 %s，抽样 %s 没闪过，识破已用过，实掉 %s", "en": "%s blow %s, roll %s not dodged, Seeing Through spent, %s lost"},
	"l_self": {"zh": "%s 自损：实掉 %s", "en": "%s self loss: %s lost"},
	"l_replay": {"zh": "%s 重发：回到第一次结果，不再加", "en": "%s sent again: the first result back, nothing added"},
	"l_over": {"zh": "（先手准备就此结束）", "en": " (Head Start ends here)"},
	"r_sum": {"zh": "先手合计 +%s · 掉血 %s · 识破%s · 洞察仍为 %s", "en": "Head Start +%s in all · %s lost · Seeing Through %s · insight still %s"},
	"see_used": {"zh": "已用", "en": "used"},
	"see_left": {"zh": "未用", "en": "unused"},
	"r_guess": {"zh": "你猜第二击 +%s，实际 +%s：%s（不影响判定）", "en": "You guessed +%s for the second hit, it was +%s: %s (not judged)"},
	"r_guess_wait": {"zh": "你猜第二击 +%s，揭晓后对照", "en": "You guessed +%s for the second hit; compared once shown"},
	"right": {"zh": "猜对了", "en": "right"},
	"wrong": {"zh": "没猜中", "en": "not this time"},
	"v_met": {"zh": "达成：识破挡下 %s，生命无损，两次命中 +3、+6。", "en": "Met: Seeing Through stopped %s, no life lost, the hits added 3 and 6."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_show": {"zh": "还没全部揭晓", "en": "not all shown"},
	"g_block": {"zh": "识破没挡住这次来袭", "en": "Seeing Through did not stop the blow"},
	"g_loss": {"zh": "掉了 %s 生命", "en": "%s life lost"},
	"g_second": {"zh": "两次命中是 %s，不是 +3、+6", "en": "the hits added %s, not 3 and 6"},
	"r_compare": {"zh": "对照（不判题）：原样 先手 %s、掉血 %s；你的 先手 %s、掉血 %s。", "en": "Compared (no verdict): original Head Start %s, %s lost; yours Head Start %s, %s lost."},
	"r_bad": {"zh": "做不到", "en": "Not possible"},
	"r_all_shown": {"zh": "都揭晓了", "en": "All shown"},
	"r_none_shown": {"zh": "还没有可重发的事件", "en": "Nothing to send again"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_show": {"zh": "还有 %s 步没揭晓。", "en": "%s acts still hidden."},
	"h_break": {"zh": "中断先手的是 %s：实际掉了 %s 生命。", "en": "%s ended Head Start: %s life really lost."},
	"h_kept": {"zh": "先手没被中断。", "en": "Head Start was not broken."},
	"h_see": {"zh": "识破抵消 = %s ＋ %s × 洞察 %s = %s；来袭 %s，还差 %s。", "en": "Seeing Through stops %s + %s × insight %s = %s; the blow is %s, %s short."},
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
static func open(host: Node, scene := T.SC_MAIN, room := Vector2.ZERO) -> P07TrialHeadstartWindow:
	if host == null:
		return null
	var w := P07TrialHeadstartWindow.new()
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


func set_pick(n: int) -> bool:
	return _apply(T.pick(trial, n), "pick:%d" % n)


func set_guess(n: int) -> bool:
	return _apply(T.guess(trial, n), "guess:%d" % n)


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


## "#n" for an event id by its place in the scene's run
static func tag_of(scene: String, id: String) -> String:
	var evs := T.events(scene)
	for i in evs.size():
		if String((evs[i] as Dictionary)["id"]) == id:
			return "#%d" % (i + 1)
	return id


static func run_line(scene: String) -> String:
	var parts: PackedStringArray = []
	var i := 0
	for ev in T.events(scene):
		i += 1
		var tag := "#%d" % i
		match String(ev["side"]):
			"me":
				if String(ev["kind"]) == D.M_COUNTER:
					parts.append(tx("run_counter") % tag)
				elif not bool(ev["hit"]):
					parts.append(tx("run_miss") % tag)
				elif int(ev.get("segments", 1)) > 1:
					parts.append(tx("run_hit3") % tag)
				else:
					parts.append(tx("run_hit") % tag)
			"foe":
				parts.append(tx("run_blow") % [tag, str(int(ev["loss"]))])
			_:
				parts.append(tx("run_self") % [tag, str(int(ev["amount"]))])
	return tx("r_run") % " → ".join(parts)


func result() -> Dictionary:
	return _res


## The receipt lines of one copy
func side_lines(sd: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var scene := String(_res["scene"])
	var over := false
	for line in sd["lines"]:
		var tag := tag_of(scene, String(line["id"]))
		var text := ""
		if bool(line["replay"]):
			text = tx("l_replay") % tag
		else:
			match String(line["side"]):
				"me":
					if String(line["kind"]) == D.M_COUNTER:
						text = tx("l_counter") % tag
					elif not bool(line["hit"]):
						text = tx("l_miss") % tag
					elif int(line["head_n"]) > 0:
						text = tx("l_hit") % [tag, str(int(line["head_n"])), str(int(line["head"]))]
					else:
						text = tx("l_hit_over") % tag
					if int(line["segments"]) > 1:
						text += tx("l_segments") % str(int(line["segments"]))
				"foe":
					if int(line["loss_in"]) == 0:
						text = tx("l_blow_held") % tag
					elif int(line["absorbed"]) > 0:
						text = tx("l_blow") % [tag, str(int(line["loss_in"])), str(int(line["roll"])), str(int(line["absorbed"])), str(int(line["loss"]))]
					else:
						text = tx("l_blow_spent") % [tag, str(int(line["loss_in"])), str(int(line["roll"])), str(int(line["loss"]))]
				_:
					text = tx("l_self") % [tag, str(int(line["loss_in"]))]
			if int(line["loss"]) > 0 and not over:
				over = true
				text += tx("l_over")
		out.append(text)
	return out


func sum_line(sd: Dictionary) -> String:
	return tx("r_sum") % [str(int(sd["total"])), str(int(sd["lost"])), tx("see_used") if bool(sd["see_used"]) else tx("see_left"),
		str(int(sd["insight_after"]))]


func guess_line() -> String:
	var g := int(_res["guess"])
	if g < 0:
		return ""
	if int(_res["second"]) < 0:
		return tx("r_guess_wait") % str(g)
	return tx("r_guess") % [str(g), str(int(_res["second"])), tx("right") if bool(_res["guess_right"]) else tx("wrong")]


func verdict_line() -> String:
	var mine: Dictionary = _res["mine"]
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % tag_of(String(_res["scene"]), String(mine["blows"][0]["id"]))
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_SHOW:
				parts.append(tx("g_show"))
			T.G_BLOCK:
				parts.append(tx("g_block"))
			T.G_LOSS:
				parts.append(tx("g_loss") % str(int(mine["lost"])))
			T.G_SECOND:
				parts.append(tx("g_second") % ", ".join(PackedStringArray((mine["gains"] as Array).map(func(x): return "+%d" % int(x)))))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	var o: Dictionary = _res["original"]
	var m: Dictionary = _res["mine"]
	return tx("r_compare") % [str(int(o["total"])), str(int(o["lost"])), str(int(m["total"])), str(int(m["lost"]))]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_show":
				out.append(tx(key) % str(a[0]))
			"h_break":
				out.append(tx(key) % [tag_of(String(_res["scene"]), String(a[0])), str(a[1])])
			"h_see":
				out.append(tx(key) % [str(a[0]), str(a[1]), str(a[2]), str(a[3]), str(a[4]), str(a[5])])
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
	_line_in(_list, tx("known") % str(T.ROLL), 15, INK)
	_line_in(_list, tx("g_pick"), 17, GOLD)
	var pr := _flow(_list, "Picks")
	for n in T.PICKS:
		var at := int(n)
		var label := tx("pick_orig") % str(at) if at == T.ORIGINAL_INSIGHT else tx("pick") % str(at)
		pick_keys[str(at)] = _chip(pr, label, at == int(trial["pick"]), func(): set_pick(at))
	_line_in(_list, tx("g_guess"), 17, GOLD)
	var gr := _flow(_list, "Guess")
	for n in T.GUESSES:
		var at := int(n)
		guess_keys[str(at)] = _chip(gr, tx("guess") % str(at), at == int(trial["guess"]), func(): set_guess(at))
	var rr := _flow(_list, "Reveal")
	var picked := int(trial["pick"]) > 0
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


func _refresh_right() -> void:
	_clear(_right)
	var scene := String(_res["scene"])
	_line_in(_right, run_line(scene), 15, DIM)
	_line_in(_right, tx("r_shown") % [str(int(_res["shown"])), str(int(_res["count"]))], 15, DIM)
	var o: Dictionary = _res["original"]
	_line_in(_right, tx("r_col") % (tx("r_orig") % str(T.ORIGINAL_INSIGHT)), 16, GOLD)
	for line in side_lines(o):
		_line_in(_right, line, 15, DIM)
	_line_in(_right, sum_line(o), 15, DIM)
	var m: Dictionary = _res["mine"]
	if not m.is_empty():
		_line_in(_right, tx("r_col") % (tx("r_mine") % str(int(m["insight"]))), 16, GOLD)
		for line in side_lines(m):
			_line_in(_right, line, 15, INK)
		_line_in(_right, sum_line(m), 15, INK)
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
	retry_key.disabled = (trial["acts"] as Array).is_empty() and int(trial["pick"]) == 0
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
