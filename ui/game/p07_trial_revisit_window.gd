## P07-T28 Andreus window ("原地再挑战，只走一步到 B"). Marked "practice only", sample map. Left: the sample (the main
## start and the A2 starts), what is known, the map A — E — B (only neighbouring edges; a place key walks one step), the
## status (where, encounter, enemy, chances, countdown, steps from the first meeting, what is carried), the page's own
## choices from the module (greyed ones with their reason), take / tidy / drop the first item, challenge again, another
## enemy, save and read back, send the same confirm again, a confirm from an older page, and [Try it] to open the goal.
## No route is ever chosen for the player. Right: the recovery page read back after the slip, the original column
## (straight to B) and the player's column act by act with the module's receipts, then (goal open) met or what is
## missing; an A2 sample shows a comparison instead. [Hint] adds one level. [Retry], [Undo], [Back].
class_name P07TrialRevisitWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_revisit.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PLACES: Array[String] = ["A", "E", "B"]
## The non-page keys, in their order on the left
const MOVES: Array[String] = ["take", "tidy", "drop", "again", "swap", "save", "resend", "stale"]

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 原地再挑战，只走一步到 B（演练）", "en": "Andreus · challenge again on the spot, one step to B (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 模拟图", "en": "Practice only · no score or reward · sample map"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"sm_main": {"zh": "原题", "en": "Main"},
	"sm_zero": {"zh": "余量零", "en": "No Wits left"},
	"sm_drop": {"zh": "首件已丢", "en": "First item dropped"},
	"sm_plain": {"zh": "马库斯没跑掉", "en": "Marcus caught"},
	"known": {"zh": "已知：安德烈乌斯在普通战点 E，无额外牌。第一手偷到了首件，拿走、整理完，花 1 次溜走，存档读回到这里。步数从第一次接敌起算；走一步倒计时减 1。路线由你自己选，不会自动走。",
		"en": "Known: Andreus is on the ordinary battle point E, no extra card. The first hand stole the first item; he took it, tidied, paid 1 to slip away, and the save was read back here. Steps count from the first meeting; each step costs 1 countdown. You choose the way; nothing walks for you."},
	"known_plain": {"zh": "已知：马库斯（普通角色）在 E 用概率逃跑，取样没过，直接开战；之后不能走路。只作对照。",
		"en": "Known: Marcus (an ordinary hero) tried the probability escape on E, the roll failed and the fight started; no walking after that. Compared only."},
	"g_map": {"zh": "简图（只有相邻边，点地点走一步）", "en": "Map (neighbours only; a place walks one step)"},
	"status": {"zh": "你在 %s · 第 %s 次接敌 · 第 %s 个敌人 · 随机应变 %s · 倒计时 %s · 已走 %s 步", "en": "At %s · encounter %s · enemy %s · Wits %s · countdown %s · steps taken %s"},
	"carried": {"zh": "随身：%s", "en": "Carried: %s"},
	"none": {"zh": "无", "en": "none"},
	"item": {"zh": "%s（%s 格）", "en": "%s (%s cells)"},
	"stay": {"zh": "已脱身 · 原敌仍在场上", "en": "Got away · the enemy is still there"},
	"g_page": {"zh": "本页选择（来自模块）", "en": "This page's choices (from the module)"},
	"row_key": {"zh": "%s（%s）", "en": "%s (%s)"},
	"row_pct": {"zh": "%s %s%%（%s）", "en": "%s %s%% (%s)"},
	"free": {"zh": "免费", "en": "free"},
	"cost": {"zh": "耗 %s 次", "en": "%s Wit"},
	"greyed": {"zh": "灰（%s）：%s", "en": "Greyed (%s): %s"},
	"g_more": {"zh": "接敌与场上", "en": "The encounter and the spot"},
	"k_take": {"zh": "拿走", "en": "Take it"},
	"k_tidy": {"zh": "整理完", "en": "Done tidying"},
	"k_drop": {"zh": "丢掉首件", "en": "Drop the first item"},
	"k_again": {"zh": "再次挑战", "en": "Challenge again"},
	"k_swap": {"zh": "换一个敌人", "en": "Another enemy"},
	"k_save": {"zh": "存档并读回", "en": "Save and read back"},
	"k_resend": {"zh": "同一次确认再发", "en": "Same confirm again"},
	"k_stale": {"zh": "旧页面上的确认", "en": "Confirm from an old page"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：带着首件，再与原敌接敌一次，保留至少一次随机应变，最多走一步到 B。", "en": "Goal: keep the first item, meet the same enemy once more, keep at least one Wit, and reach B in one step at most."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_page": {"zh": "恢复页（读档后）：", "en": "Recovery page (read back):"},
	"r_where": {"zh": "%s · 第 %s 次接敌 · 第 %s 个敌人 · 随机应变 %s · 倒计时 %s · 已走 %s 步 · 随身 %s", "en": "%s · encounter %s · enemy %s · Wits %s · countdown %s · steps taken %s · carrying %s"},
	"r_next": {"zh": "同一个敌人下一手偷取 %s%%", "en": "The same enemy's next steal %s%%"},
	"r_orig": {"zh": "原样（直接走 B）：", "en": "Original (straight to B):"},
	"r_mine": {"zh": "你的走法：", "en": "Your way:"},
	"r_none": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"r_sum": {"zh": "终点 %s · %s 步 · 余时 %s · 随机应变 %s · %s · %s", "en": "End %s · steps taken %s · time left %s · Wits %s · %s · %s"},
	"meet_new": {"zh": "与原敌新遭遇 %s 次", "en": "new encounters with the same enemy: %s"},
	"meet_none": {"zh": "未再接敌", "en": "not met again"},
	"meet_other": {"zh": "现在是另一个敌人", "en": "another enemy now"},
	"item_kept": {"zh": "首件仍在", "en": "first item kept"},
	"item_gone": {"zh": "首件不在", "en": "first item gone"},
	"l_walk": {"zh": "走到 %s：倒计时 %s，第 %s 步", "en": "Walk to %s: countdown %s, step %s"},
	"l_walk_e": {"zh": "走到 E：倒计时 %s，第 %s 步，同一个敌人，第 %s 次接敌", "en": "Walk to E: countdown %s, step %s, same enemy, encounter %s"},
	"l_again": {"zh": "再次挑战：不费步，第 %s 次接敌，本次已偷 0 件", "en": "Challenge again: no step, encounter %s, nothing stolen this time"},
	"l_req": {"zh": "%s：%s", "en": "%s: %s"},
	"l_take": {"zh": "拿走 %s", "en": "Took %s"},
	"l_tidy": {"zh": "整理完，回到这一页", "en": "Done tidying, back to the page"},
	"l_drop": {"zh": "丢掉 %s", "en": "Dropped %s"},
	"l_swap": {"zh": "换了一个敌人：第 %s 个敌人，第 %s 次接敌", "en": "Another enemy: enemy %s, encounter %s"},
	"l_save": {"zh": "存档并读回：仍在 %s，随机应变 %s，倒计时 %s", "en": "Saved and read back: still at %s, Wits %s, countdown %s"},
	"o_stay": {"zh": "脱身了，原敌仍在（花 %s 次）", "en": "got away, the enemy stays (paid %s)"},
	"o_battle": {"zh": "进入战斗（演练到此为止）", "en": "into the fight (the practice stops here)"},
	"o_pick": {"zh": "%s%% 取样 %s，偷到 %s", "en": "%s%% rolled %s, got %s"},
	"o_forced": {"zh": "%s%% 取样 %s，失手，只能迎战", "en": "%s%% rolled %s, caught: fight"},
	"o_roll_stay": {"zh": "%s%% 取样 %s，脱身了", "en": "%s%% rolled %s, got away"},
	"o_roll_battle": {"zh": "%s%% 取样 %s，没跑掉，开战", "en": "%s%% rolled %s, not away: fight"},
	"v_met": {"zh": "达成：带着首件，与原敌再接敌一次，余 %s 次，1 步到 B。", "en": "Met: first item kept, met the same enemy again, %s left, B in one step."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_meet": {"zh": "没有与原敌再接敌", "en": "the same enemy was not met again"},
	"g_enemy": {"zh": "现在是另一个敌人，不算原敌", "en": "another enemy is not the original"},
	"g_item": {"zh": "首件不在身上", "en": "the first item is not carried"},
	"g_left": {"zh": "随机应变已用完", "en": "no Wits left"},
	"g_where": {"zh": "还不在 B", "en": "not on B"},
	"g_steps": {"zh": "走了 %s 步，多于 1 步", "en": "steps taken: %s, more than one"},
	"r_compare": {"zh": "对照（不判题）：原样 %s；你的 %s。", "en": "Compared (no verdict): original %s; yours %s."},
	"r_replay": {"zh": "同一次确认，回到第一次结果，没有再扣次或再开遭遇", "en": "The same confirm: the first result again, nothing paid or opened again"},
	"r_no_request": {"zh": "还没有确认过", "en": "Nothing confirmed yet"},
	"r_stale": {"zh": "旧页面上的确认，没有发出", "en": "A confirm from an older page; not sent"},
	"r_no_stage": {"zh": "现在不是时候", "en": "Not now"},
	"r_no_item": {"zh": "没带着它", "en": "Not carried"},
	"r_time": {"zh": "倒计时不够", "en": "Not enough countdown"},
	"r_bad": {"zh": "走不过去", "en": "No way there"},
	"r_not_here": {"zh": "这一页没有这个选择", "en": "Not on this page"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_compare": {"zh": "这个样本只作对照。", "en": "This sample is compared only."},
	"h_meet": {"zh": "差的是再次接敌：你还没有和原敌开新的一次遭遇（新遭遇 %s 次）。", "en": "What is short is meeting again: no new encounter with the same enemy yet (%s)."},
	"h_steps": {"zh": "差的是步数：走了 %s 步，目标最多 1 步。", "en": "What is short is the steps: %s taken, one at most."},
	"h_rest": {"zh": "接敌与步数都够了，还差别的条件。", "en": "Meeting and steps are fine; something else is short."},
	"h_again": {"zh": "脱身后原敌还在 E：「再次挑战」是同一个敌人开新遭遇，不费步，已偷的件数照旧，本次件数与格数清零；「换一个敌人」是生成新的敌人，不算原敌。",
		"en": "After getting away the same enemy stays on E: Challenge again opens a new encounter with it, no step, what was taken stays taken, this encounter's count starts at zero; Another enemy makes a new enemy, which is not the original."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var map_keys: Dictionary = {}
var row_keys: Dictionary = {}
var move_keys: Dictionary = {}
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


static func rt(key: String) -> String:
	return R.text(key, lang())


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample := T.SM_MAIN, room := Vector2.ZERO) -> P07TrialRevisitWindow:
	if host == null:
		return null
	var w := P07TrialRevisitWindow.new()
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
## keyboard after the rebuild ("sample:<s>", "map:<p>", "row:<act>", "move:<m>", "try")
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
		"map":
			found = map_keys.get(parts[1], null)
		"row":
			found = _usable(row_keys.get(parts[1], null))
		"move":
			found = move_keys.get(parts[1], null)
		"try":
			found = try_key
	if found == null and parts[0] != "":
		found = _usable(map_keys.get("B", null))
	return found


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func walk(to: String) -> bool:
	return _apply(T.act(trial, ["walk", to]), "map:" + to)


func confirm(act_id: String) -> bool:
	return _apply(T.act(trial, ["req", act_id]), "row:" + act_id)


func move(m: String) -> bool:
	var a: Array = [m]
	match m:
		"drop":
			a = ["drop", String(_res["origin"]["got"])]
		"stale":
			a = ["stale", R.A_FREE]
	return _apply(T.act(trial, a), "move:" + m)


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "map:B")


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
	return tx(key) if TEXT.has(key) else rt(why)


static func item_name(key: String) -> String:
	var d := P.item_def(key)
	return Names.of(d, UiText.lang) if d != null else key


static func items_text(keys: Array) -> String:
	if keys.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for k in keys:
		parts.append(tx("item") % [item_name(String(k)), str(P.cells_of(String(k)))])
	return ("、" if lang() == "zh" else ", ").join(parts)


static func row_text(r: Dictionary) -> String:
	var cost := tx("free") if int(r["cost"]) == 0 else tx("cost") % str(int(r["cost"]))
	if int(r["pct"]) >= 0 and int(r["pct"]) < 100:
		return tx("row_pct") % [rt(String(r["id"])), str(int(r["pct"])), cost]
	return tx("row_key") % [rt(String(r["id"])), cost]


func result() -> Dictionary:
	return _res


static func where_line(b: Dictionary) -> String:
	return tx("r_where") % [String(b["pos"]), str(int(b["enc"])), str(int(b.get("inst", 1))), str(int(b["left"])),
		str(int(b["countdown"])), str(int(b["steps"])), items_text(b["carried"])]


## The receipt of one act from the module
static func act_line(line: Dictionary) -> String:
	var a: Array = line["a"]
	var after: Dictionary = line["after"]
	var res: Variant = line["res"]
	match String(a[0]):
		"walk":
			if String(a[1]) == "E":
				return tx("l_walk_e") % [str(int(after["countdown"])), str(int(after["steps"])), str(int(after["enc"]))]
			return tx("l_walk") % [String(a[1]), str(int(after["countdown"])), str(int(after["steps"]))]
		"again":
			return tx("l_again") % str(int(after["enc"]))
		"take":
			var got: Array = after["carried"]
			return tx("l_take") % (item_name(String(got[got.size() - 1])) if not got.is_empty() else "")
		"tidy":
			return tx("l_tidy")
		"drop":
			return tx("l_drop") % item_name(String(a[1]))
		"swap":
			return tx("l_swap") % [str(int(after["inst"])), str(int(after["enc"]))]
		"save":
			return tx("l_save") % [String(after["pos"]), str(int(after["left"])), str(int(after["countdown"]))]
		"req":
			return tx("l_req") % [rt(String(a[1])), outcome_text(res as Dictionary)]
	return String(a[0])


static func outcome_text(r: Dictionary) -> String:
	var roll := int(r["roll"])
	match String(r["outcome"]):
		"stay":
			return tx("o_roll_stay") % [str(int(r["pct"])), str(roll)] if roll >= 0 else tx("o_stay") % str(int(r["cost"]))
		"battle":
			return tx("o_roll_battle") % [str(int(r["pct"])), str(roll)] if roll >= 0 else tx("o_battle")
		"pick":
			return tx("o_pick") % [str(int(r["pct"])), str(roll), item_name(String(r["got"]))]
		"forced":
			return tx("o_forced") % [str(int(r["pct"])), str(roll)]
	return reason(String(r["why"]))


static func sum_line(sd: Dictionary) -> String:
	var meet := tx("meet_other") if not bool(sd["same_enemy"]) else (tx("meet_new") % str(int(sd["new_enc"])) if int(sd["new_enc"]) > 0 else tx("meet_none"))
	return tx("r_sum") % [String(sd["pos"]), str(int(sd["steps"])), str(int(sd["countdown"])), str(int(sd["left"])), meet,
		tx("item_kept") if bool(sd["got_kept"]) else tx("item_gone")]


func verdict_line() -> String:
	var mine: Dictionary = _res["mine"]
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % str(int(mine["left"]))
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		if String(g) == T.G_STEPS:
			parts.append(tx("g_steps") % str(int(mine["steps"])))
		else:
			parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func compare_line() -> String:
	return tx("r_compare") % [sum_line(_res["original"]), sum_line(_res["mine"])]


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_meet", "h_steps":
				out.append(tx(key) % str(a[0]))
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
	sample_keys.clear()
	map_keys.clear()
	row_keys.clear()
	move_keys.clear()
	var sample := String(trial["sample"])
	var m: Dictionary = _res["mine"]
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLES:
		var at := k
		sample_keys[at] = _chip(sr, tx("sm_" + at), at == sample, func(): set_sample(at))
	_line_in(_list, tx("known_plain") if sample == T.SM_PLAIN else tx("known"), 15, INK)
	_line_in(_list, tx("g_map"), 17, GOLD)
	var mr := _flow(_list, "Map")
	for i in PLACES.size():
		var at := PLACES[i]
		map_keys[at] = _chip(mr, at, at == String(m["pos"]), func(): walk(at))
	_line_in(_list, tx("status") % [String(m["pos"]), str(int(m["enc"])), str(int(m["inst"])), str(int(m["left"])),
		str(int(m["countdown"])), str(int(m["steps"]))], 15, INK)
	_line_in(_list, tx("carried") % items_text(m["carried"]), 15, INK)
	if bool(m["stay"]):
		_line_in(_list, tx("stay"), 15, DIM)
	_line_in(_list, tx("g_page"), 17, GOLD)
	var pr := _flow(_list, "Page")
	var greyed := {}
	for r in m["rows"]:
		var row: Dictionary = r
		var at := String(row["id"])
		var k := _key(row_text(row), func(): confirm(at))
		k.disabled = String(row["why"]) != ""
		if k.disabled:
			var why := String(row["why"])
			if not greyed.has(why):
				greyed[why] = []
			(greyed[why] as Array).append(rt(at))
		row_keys[at] = k
		pr.add_child(k)
	for why in greyed:
		_line_in(_list, tx("greyed") % [rt(String(why)), ("、" if lang() == "zh" else ", ").join(PackedStringArray(greyed[why]))], 14, DIM)
	_line_in(_list, tx("g_more"), 17, GOLD)
	var gr := _flow(_list, "Moves")
	for mv in MOVES:
		var at := mv
		move_keys[at] = _key(tx("k_" + at), func(): move(at))
		gr.add_child(move_keys[at])
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	tr_row.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["origin"]
	_line_in(_right, tx("r_page"), 16, GOLD)
	_line_in(_right, where_line(o), 15, DIM)
	var page := T.side(String(trial["sample"]), [["again"]]) if String(o["pos"]) == "E" and bool(o["stay"]) else {}
	if not page.is_empty():
		_line_in(_right, tx("r_next") % str(int(page["steal_pct"])), 15, DIM)
	var orig: Dictionary = _res["original"]
	_line_in(_right, tx("r_orig"), 16, GOLD)
	for line in orig["lines"]:
		_line_in(_right, act_line(line) if bool(line["ok"]) else reason(String(line["why"])), 15, DIM)
	_line_in(_right, sum_line(orig), 15, DIM)
	var m: Dictionary = _res["mine"]
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (m["lines"] as Array).is_empty():
		_line_in(_right, tx("r_none"), 15, DIM)
	for line in m["lines"]:
		_line_in(_right, act_line(line), 15, INK)
	_line_in(_right, sum_line(m), 15, INK)
	if String(_res["state"]) == T.ST_COMPARE:
		_line_in(_right, compare_line(), 16, GOLD)
	elif bool(trial["goal"]) and String(_res["state"]) in [T.ST_MET, T.ST_NOT_YET]:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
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
