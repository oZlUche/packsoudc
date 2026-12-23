## P07-T34 waymark window ("两枚路标走到 6 号"). Marked "practice only". Left: the sample (the main start, or with
## 04S3 as well), what is known, the change targets with their distance from where you stand and why one cannot be
## picked, Far Reach on or off, what a confirm would draw from (chances only, no result before it), confirm or cancel,
## take or keep a single result (04S3), a step to each road out of here (and to 6, which no road reaches from the
## start), where you stand / changes left / the waymarks / the walk so far, the same confirm again, save and read
## back, next chapter, an older copy's callback, and [Try it] for the goal. Nothing is chosen or walked for the player.
## Right: the sample map (L2-07's own), the original (the same acts without 04P2) and the player's acts with the
## module's receipts, then (goal open) met or what is missing; the 04S3 sample shows a comparison instead. [Hint] adds
## one level. [Retry], [Undo], [Back].
class_name P07TrialWaymarkWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const W := preload("res://ui/game/p07_star_reroll_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
## The map is drawn 572 wide; inside the right column it is shown a little smaller
const MAP_SCALE := 0.96
## The keys below the steps, in their order
const MOVES: Array[String] = ["resend", "save", "chapter", "stale"]

const TEXT := {
	"title": {"zh": "占星师 · 两枚路标走到 6 号（演练）", "en": "Astrologer · two waymarks to node 6 (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 不改正式地图", "en": "Practice only · no score or reward · no real map changes"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"sm_main": {"zh": "原题", "en": "Main"},
	"sm_regret": {"zh": "加上悔棋", "en": "With Take Back"},
	"known": {"zh": "已知：持有%s和%s，从 0 号出发，本章能改星两次。改的点要从 2 或 3 条边外选才给路标。", "en": "Known: holding %s and %s, starting at 0, two star changes this chapter. Only a change from 2 or 3 edges away gives a waymark."},
	"known_regret": {"zh": "已知：另持有%s，每次结果揭晓后由你决定采用还是保留原类型；保留原类型不给路标。只作对照。", "en": "Known: also holding %s; after each result you take it or keep the old type, and keeping gives no waymark. Compared only."},
	"g_targets": {"zh": "改星目标（点一个）", "en": "Change target (pick one)"},
	"tg": {"zh": "%s 号 · %s 条边", "en": "%s · distance %s"},
	"tg_far": {"zh": "%s 号 · 3 条边（要远引）", "en": "%s · distance 3 (Far Reach)"},
	"tg_no": {"zh": "%s 号（%s）", "en": "%s (%s)"},
	"far": {"zh": "用%s", "en": "Use %s"},
	"tw_progress": {"zh": "动过了", "en": "touched"},
	"tw_far": {"zh": "超过 3 条边", "en": "beyond 3"},
	"tw_changed": {"zh": "本章改过", "en": "changed"},
	"tw_here": {"zh": "你在这里", "en": "here"},
	"tw_visited": {"zh": "去过了", "en": "visited"},
	"pick_none": {"zh": "还没选目标。", "en": "No target picked."},
	"pv": {"zh": "从 %s 条边外改 %s 号（现在是%s），确认后按这些机会抽（结果确认后才显示）：%s", "en": "Changing %s at distance %s (now %s); a confirm draws by these chances (the result shows after it): %s"},
	"pv_why": {"zh": "不能确认：%s", "en": "Cannot confirm: %s"},
	"k_confirm": {"zh": "确认改星", "en": "Confirm the change"},
	"k_cancel": {"zh": "取消选择", "en": "Cancel the pick"},
	"wait": {"zh": "%s 号揭晓：%s（原来是%s）。", "en": "%s turned out: %s (it was %s)."},
	"k_adopt": {"zh": "采用%s", "en": "Take %s"},
	"k_keep": {"zh": "保留%s", "en": "Keep %s"},
	"g_walk": {"zh": "走一步（从 %s 号出发）", "en": "One step (from %s)"},
	"k_step": {"zh": "走到 %s 号", "en": "Walk to %s"},
	"k_resend": {"zh": "同一次确认再发", "en": "Same confirm again"},
	"k_save": {"zh": "存档并读回", "en": "Save and read back"},
	"k_chapter": {"zh": "进入下一章", "en": "Next chapter"},
	"k_stale": {"zh": "旧副本的回调", "en": "Old copy's callback"},
	"status": {"zh": "你在 %s 号 · 本章还能改 %s 次 · 第 %s 章", "en": "At %s · changes left this chapter: %s · chapter %s"},
	"marks": {"zh": "路标：%s", "en": "Waymarks: %s"},
	"mark": {"zh": "指向 %s 号（还差 %s 条边）", "en": "to %s (distance %s)"},
	"walk": {"zh": "本章已走 %s 步，走路用时 %s，用掉路标 %s 枚", "en": "This chapter: %s steps, walking time %s, waymarks used %s"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：恰好走两步停在 6 号，路上真的用掉两枚不同的路标，走路用时合计为 0。不要求改成哪种点。仅本题把改星都放在起点规划。", "en": "Goal: reach node 6 in exactly two steps, really using two different waymarks on the way, walking time adding up to 0. No node type is asked for. Only this practice plans every change at the start."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（同样的改星和路线，没有%s）：", "en": "Original (the same changes and route, without %s):"},
	"r_mine": {"zh": "你的：", "en": "Yours:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"l_confirm": {"zh": "改星 %s 号：%s", "en": "Changed %s: %s"},
	"l_shown": {"zh": "改星 %s 号：揭晓%s，等你定", "en": "Changed %s: %s shown, waiting"},
	"l_adopt": {"zh": "采用%s", "en": "Took %s"},
	"l_keep": {"zh": "保留原类型%s（不给路标）", "en": "Kept the old type %s (no waymark)"},
	"l_step": {"zh": "%s 号 → %s 号：用时 %s，%s", "en": "%s → %s: time %s, %s"},
	"l_mark": {"zh": "用掉指向 %s 号的路标", "en": "used the waymark to %s"},
	"l_nomark": {"zh": "没有用路标", "en": "no waymark used"},
	"l_save": {"zh": "存档并读回：状态照旧", "en": "Saved and read back: the same state"},
	"l_chapter": {"zh": "进入第 %s 章，未用的路标作废", "en": "Chapter %s: unused waymarks lapse"},
	"l_marks": {"zh": "（路标 %s 枚）", "en": " (waymarks: %s)"},
	"r_end": {"zh": "停在 %s 号 · 走路用时 %s · 时钟 %s", "en": "Ends at %s · walking time %s · clock %s"},
	"v_met": {"zh": "达成：两步到 6 号，用掉两枚不同的路标，走路用时 0。", "en": "Met: node 6 in two steps, two different waymarks used, walking time 0."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_where": {"zh": "没有停在 6 号", "en": "not standing on 6"},
	"g_steps": {"zh": "不是恰好两步", "en": "not exactly two steps"},
	"g_marks": {"zh": "没有用掉两枚不同的路标", "en": "not two different waymarks used"},
	"g_time": {"zh": "走路用时不是 0", "en": "walking time is not 0"},
	"r_compare": {"zh": "对照（不判题）：原样走路用时 %s；你的走路用时 %s，用掉路标 %s 枚。", "en": "Compared (no verdict): the original's walking time %s; yours %s, waymarks used %s."},
	"r_replay": {"zh": "同一次确认，回到第一次结果，没有再记一次", "en": "The same confirm: the first answer again, nothing recorded again"},
	"r_stale": {"zh": "旧副本的回调，不能操作现在这份", "en": "An older copy's callback; it cannot touch this one"},
	"r_no_confirm": {"zh": "还没有确认过", "en": "Nothing confirmed yet"},
	"r_no_pick": {"zh": "先选一个目标", "en": "Pick a target first"},
	"r_stay": {"zh": "你就站在这里，没有走动", "en": "You stand here already; nothing moves"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_compare": {"zh": "这个样本只作对照。", "en": "This sample is compared only."},
	"h_short": {"zh": "现在在 %s 号；本章走了 %s 步，用时 %s，用掉路标 %s 枚。只有朝路标目标走近的一步才会用掉它。", "en": "At %s; this chapter %s steps, time %s, waymarks used %s. Only a step that brings a waymark's target closer uses it."},
	"h_dist": {"zh": "第 %s 步：%s 号离你 %s → %s 条边", "en": "Step %s: distance to %s: %s → %s"},
	"h_nodist": {"zh": "还没走过带路标的一步。", "en": "No step with a waymark out yet."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var target_keys: Dictionary = {}
var far_key: Button = null
var act_keys: Dictionary = {}
var step_keys: Dictionary = {}
var move_keys: Dictionary = {}
var try_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var map_view: P07StarRerollMap = null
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


static func sep() -> String:
	return "、" if lang() == "zh" else ", "


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample := T.SM_MAIN, room := Vector2.ZERO) -> P07TrialWaymarkWindow:
	if host == null:
		return null
	var w := P07TrialWaymarkWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(sample)
	return w


func start(sample: String) -> void:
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
	trial = T.fresh(sample)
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
## keyboard after the rebuild ("sample:<s>", "target:<id>", "far", "act:<a>", "step:<id>", "move:<m>", "try")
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
	return b if b != null and is_instance_valid(b) and not b.disabled else null


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	var found: Control = null
	match parts[0]:
		"sample":
			found = sample_keys.get(parts[1], null)
		"target":
			found = target_keys.get(int(parts[1]), null)
		"far":
			found = far_key
		"act":
			found = _usable(act_keys.get(parts[1], null))
		"step":
			found = _usable(step_keys.get(int(parts[1]), null))
		"move":
			found = _usable(move_keys.get(parts[1], null))
		"try":
			found = try_key
	if found == null and parts[0] != "":
		# a waiting result's keys first, then the first step out, then the first target
		for k in act_keys.values():
			if _usable(k) != null:
				return k
		for k in step_keys.values():
			if _usable(k) != null:
				return k
		found = target_keys.get(T.TARGETS[0], null)
	return found


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func choose(id: int) -> bool:
	return _apply(T.choose(trial, id), "target:%d" % id)


func toggle_far() -> bool:
	return _apply(T.set_far(trial, not bool(trial["far"])), "far")


func act(a: String) -> bool:
	match a:
		"confirm":
			return _apply(T.confirm(trial), "act:adopt")
		"cancel":
			return _apply(T.cancel(trial), "target:%d" % T.TARGETS[0])
		"adopt":
			return _apply(T.adopt(trial), "act:confirm")
		"keep":
			return _apply(T.keep(trial), "act:confirm")
	return false


func walk(to: int) -> bool:
	return _apply(T.step(trial, to), "step:%d" % T.GOAL_AT)


func move(m: String) -> bool:
	match m:
		"resend":
			return _apply(T.resend(trial), "move:resend")
		"save":
			return _apply(T.save(trial), "move:save")
		"chapter":
			return _apply(T.next_chapter(trial), "move:chapter")
		"stale":
			# a callback made for the copy before the last retry or sample switch
			return _apply(T.callback(trial, int(trial["gen"]) - 1, func(t): return T.step(t, 3)), "move:stale")
	return false


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "target:%d" % T.TARGETS[0])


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
	return tx(key) if TEXT.has(key) else W.why_text(why)


static func types_text(list: Array) -> String:
	if list.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for ty in list:
		parts.append(W.type_name(ty))
	return sep().join(parts)


static func target_text(row: Dictionary) -> String:
	var id := str(int(row["id"]))
	if String(row["why"]) == "":
		return tx("tg") % [id, str(int(row["dist"]))]
	if String(row["why"]) == "needs_far" and String(row["why_far"]) == "":
		return tx("tg_far") % id
	var short := "tw_" + String(row["why"])
	return tx("tg_no") % [id, tx(short) if TEXT.has(short) else W.why_text(String(row["why"]))]


func result() -> Dictionary:
	return _res


func marks_text(list: Array) -> String:
	if list.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for m in list:
		var target := int((m as Dictionary)["target"])
		var p: P07StarRerollPractice = T.run(String(trial["sample"]), trial["acts"])["p"]
		parts.append(tx("mark") % [str(target), str(p.dist_between(int(_res["here"]), target))])
	return sep().join(parts)


func walk_line(w: Dictionary) -> String:
	return tx("walk") % [str(int(w["steps"])), str(int(w["time"])), str((w["used"] as Array).size())]


static func row_line(row: Dictionary) -> String:
	var marks := tx("l_marks") % str((row.get("markers", []) as Array).size())
	match String(row["kind"]):
		"confirm":
			if bool(row["applied"]):
				return tx("l_confirm") % [str(int(row["id"])), types_text(row["types"])] + marks
			return tx("l_shown") % [str(int(row["id"])), types_text(row["types"])]
		"adopt":
			return tx("l_adopt") % W.type_name(row["type"]) + marks
		"keep":
			return tx("l_keep") % W.type_name(row["type"])
		"step":
			var used := tx("l_mark") % str(int(row["marker"])) if int(row["marker"]) >= 0 else tx("l_nomark")
			return tx("l_step") % [str(int(row["from"])), str(int(row["to"])), str(int(row["time"])), used]
		"save":
			return tx("l_save")
		"chapter":
			return tx("l_chapter") % str(int(row["ch"]))
	return String(row["kind"])


static func end_line(o: Dictionary) -> String:
	return tx("r_end") % [str(int(o["here"])), str(int((o["walk"] as Dictionary)["time"])), str(int(o["clock"]))]


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met")
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	var w: Dictionary = _res["walk"]
	return tx("r_compare") % [str(int(_res["original"]["walk"]["time"])), str(int(w["time"])), str((w["used"] as Array).size())]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var args: Array = raw[1]
		match String(raw[0]):
			"h_short":
				out.append(tx("h_short") % [str(args[0]), str(args[1]), str(args[2]), str(args[3])])
			"h_dist":
				if args.is_empty():
					out.append(tx("h_nodist"))
				for d in args:
					out.append(tx("h_dist") % [str(d[0]), str(d[1]), str(d[2]), str(d[3])])
			_:
				out.append(tx(String(raw[0])))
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


func _key(flow: HFlowContainer, text: String, cb: Callable, off := false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.disabled = off
	flow.add_child(b)
	return b


func _known() -> String:
	var line := tx("known") % [W.card_name(K.P2), W.card_name(P07StarRerollPractice.S_FAR)]
	if String(trial["sample"]) == T.SM_REGRET:
		line += "\n" + tx("known_regret") % W.card_name(P07StarRerollPractice.S_REGRET)
	return line


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	target_keys.clear()
	act_keys.clear()
	step_keys.clear()
	move_keys.clear()
	var sample := String(trial["sample"])
	var picked := int(trial["target"])
	var wait: Dictionary = _res["pending"]
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLES:
		var at := k
		sample_keys[at] = _chip(sr, tx("sm_" + at), at == sample, func(): set_sample(at))
	_line_in(_list, _known(), 15, INK)
	_line_in(_list, tx("g_targets"), 17, GOLD)
	var tr_flow := _flow(_list, "Targets")
	for row in _res["targets"]:
		var at := int((row as Dictionary)["id"])
		target_keys[at] = _chip(tr_flow, target_text(row), at == picked, func(): choose(at))
	far_key = _chip(tr_flow, tx("far") % W.card_name(P07StarRerollPractice.S_FAR), bool(trial["far"]), toggle_far)
	var ar := _flow(_list, "Acts")
	if not wait.is_empty():
		var types: Array = wait.get("types", [])
		var shown := String(types[0]) if not types.is_empty() else ""
		_line_in(_list, tx("wait") % [str(int(wait["node"])), W.type_name(shown), W.type_name(wait.get("from", ""))], 15, GOLD)
		act_keys["adopt"] = _key(ar, tx("k_adopt") % W.type_name(shown), func(): act("adopt"))
		act_keys["keep"] = _key(ar, tx("k_keep") % W.type_name(wait.get("from", "")), func(): act("keep"))
		_list.move_child(ar, _list.get_child_count() - 1)     # the note above its keys
	elif picked < 0:
		_line_in(_list, tx("pick_none"), 15, DIM)
		act_keys["confirm"] = _key(ar, tx("k_confirm"), func(): act("confirm"), true)
		_list.move_child(ar, _list.get_child_count() - 1)
	else:
		var pv := T.preview(trial)
		if String(pv["why"]) != "":
			_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
		else:
			var args := [str(int(pv["dist"])), str(picked), W.type_name(pv["from"]), W.chances_line(pv["chances"])]
			if lang() == "en":
				args = [str(picked), str(int(pv["dist"])), W.type_name(pv["from"]), W.chances_line(pv["chances"])]
			_line_in(_list, tx("pv") % args, 15, INK)
		act_keys["confirm"] = _key(ar, tx("k_confirm"), func(): act("confirm"), String(pv["why"]) != "")
		act_keys["cancel"] = _key(ar, tx("k_cancel"), func(): act("cancel"))
		_list.move_child(ar, _list.get_child_count() - 1)
	_line_in(_list, tx("g_walk") % str(int(_res["here"])), 17, GOLD)
	# where you stand, the waymarks left and the walk so far sit right above the steps (a narrow room keeps them in view)
	_line_in(_list, tx("status") % [str(int(_res["here"])), str(int(_res["left"])), str(int(_res["ch"]))], 15, GOLD)
	_line_in(_list, tx("marks") % marks_text(_res["markers"]), 15, INK)
	_line_in(_list, walk_line(_res["walk"]), 15, INK)
	var sf := _flow(_list, "Steps")
	var outs: Array = (_res["neighbors"] as Array).duplicate()
	if not outs.has(T.GOAL_AT) and int(_res["here"]) != T.GOAL_AT:
		outs.append(T.GOAL_AT)     # no road may lead there: the module says so
	for to in outs:
		var at := int(to)
		step_keys[at] = _key(sf, tx("k_step") % str(at), func(): walk(at))
	var mr := _flow(_list, "Moves")
	for m in MOVES:
		var at := m
		var off := (m == "resend" and int(trial["n"]) == 0) or (m == "stale" and int(trial["gen"]) <= 1)
		move_keys[at] = _key(mr, tx("k_" + at), func(): move(at), off)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var gr := _flow(_list, "Goal")
	try_key = _key(gr, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var holder := Control.new()
	holder.name = "MapHolder"
	_right.add_child(holder)
	map_view = P07StarRerollMap.new()
	holder.add_child(map_view)
	map_view.show_practice(T.run(String(trial["sample"]), trial["acts"])["p"], int(trial["target"]), bool(trial["far"]))
	map_view.scale = Vector2(MAP_SCALE, MAP_SCALE)
	holder.custom_minimum_size = Vector2(1.0, map_view.custom_minimum_size.y * MAP_SCALE)
	# the verdict (or the comparison) right under the map, before the receipts
	if String(_res["state"]) == T.ST_COMPARE:
		_line_in(_right, compare_line(), 16, GOLD)
	elif bool(trial["goal"]) and String(_res["state"]) in [T.ST_MET, T.ST_NOT_YET]:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	var o: Dictionary = _res["original"]
	_line_in(_right, tx("r_orig") % W.card_name(K.P2), 16, GOLD)
	for row in o["rows"]:
		_line_in(_right, row_line(row), 15, DIM)
	_line_in(_right, end_line(o), 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	_line_in(_right, end_line(_res), 15, INK)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty()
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
