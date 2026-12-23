## P07-T16 challenge window "go around a fight, keep the first fight's shield" on [P07TrialStar] (L2-07's star change,
## 04P3 Hold Fast). Left: the trial and its other seed, the boundaries, [Try it] and the goal, the facts (chapter, uses
## left, where you stand, planning or walking, the card, the route), the battle points (press one to pick it; the
## refused ones say why), the revealed pair to pick from (04S1), the walking keys ([Done planning, set off], a step
## forward or back, the rest of the route). Right: a refusal on top, the verdict, the map, the picked node (its chances
## with the real denominator, what is out and why, the cost), the last change (the old type, what it became, the uses
## left), the original run against this one (first fight, uses left, shield, the record lines), later fights, the
## record, the hints. Keys: [Change], [Undo pick], [Retry], [Hint], [Back]; the pad's back (ui_cancel) closes it.
## Reopening on a kept trial keeps its changes and a result waiting, not the pick. Nothing is saved outside the window.
class_name P07TrialStarWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_star.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const CW := preload("res://ui/game/p07_star_reroll_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const LOG_LINES := 8

const TEXT := {
	"title": {"zh": "占星师 · 改星留盾（演练）", "en": "Astrologer · go around a fight (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 样图、路线和次数是样本", "en": "Practice only, no real run · no score, reward or discovery · map, route and uses are samples"},
	"g_sample": {"zh": "题目", "en": "Starts"},
	"g_contrast": {"zh": "边界", "en": "Boundaries"},
	"s_standard": {"zh": "原题", "en": "The trial"},
	"s_other_seed": {"zh": "换种子", "en": "Another seed"},
	"s_two_results": {"zh": "两种待选", "en": "Two to pick"},
	"s_battle_only": {"zh": "仅剩原类", "en": "Only the old type"},
	"s_special_only": {"zh": "全特殊", "en": "Special only"},
	"s_build_fail": {"zh": "改不成（构造）", "en": "Can't be made (constructed)"},
	"n_other_seed": {"zh": "同一道题换一个种子：抽到的类型会不同，判法一样", "en": "The same trial with another seed: other types are drawn, judged the same way"},
	"n_two_results": {"zh": "边界：持%s，揭晓两种必须选一个；关窗再开仍是这两种。不设目标", "en": "Boundary: %s held, two types are revealed and one must be picked; closing and reopening shows the same two. No goal"},
	"n_battle_only": {"zh": "边界：本图随机池只有战斗，去掉原类后没有可变的，不扣次数、点照旧。不设目标", "en": "Boundary: this map's pool has battles only; without the old type nothing is left, no use is spent, nothing changes. No goal"},
	"n_special_only": {"zh": "边界：全是特殊点，没有能改的点，不扣次数。不设目标", "en": "Boundary: special points only, nothing may be changed, no use is spent. No goal"},
	"n_build_fail": {"zh": "边界（构造）：这张图放不进敌人，10 号抽到战斗就改不成，不扣次数、点照旧；持%s。不设目标", "en": "Boundary (constructed): no foe can be placed on this map, so 10 drawn into a battle can't be made; no use is spent, it stays; %s held. No goal"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：沿路线走，让 %d 号成为本章首战，%s至少 %d 盾", "en": "Goal: walk the route so that %d is the chapter's first fight, with at least %d shield from %s"},
	"goal_none": {"zh": "仅演练：这里不设目标", "en": "Practice only: no goal here"},
	"f_status": {"zh": "第 %d 章 · 剩 %d 次（每章 %d 次）· 站在 %d 号", "en": "Chapter %d · %d use(s) left (%d a chapter) · at %d"},
	"f_plan": {"zh": "规划中：在起点改星，改完点「结束规划」再出发", "en": "Planning: change stars at the start, then press Done planning to set off"},
	"f_walk": {"zh": "行走中：本题只在起点改星，这是演练的限制；正式出征路上也能改", "en": "Walking: this trial changes stars only at the start, a limit of the practice; a real run can change them on the way"},
	"f_card": {"zh": "持牌 %s：%s", "en": "Card %s: %s"},
	"f_route": {"zh": "路线：%s", "en": "Route: %s"},
	"route_node": {"zh": "%d %s", "en": "%d %s"},
	"g_points": {"zh": "战斗点（点一下选中；本题只改 %s 号）", "en": "Battle points (press one to pick it; this trial changes only %s)"},
	"g_points_any": {"zh": "可选的点", "en": "Points"},
	"pt": {"zh": "%d 号 %s · %s", "en": "%d %s · %s"},
	"pt_changed": {"zh": "%d 号 %s→%s · 已改", "en": "%d %s→%s · changed"},
	"st_ok": {"zh": "可改", "en": "open"},
	"st_far": {"zh": "超距", "en": "too far"},
	"st_needs_far": {"zh": "要远引", "en": "needs Far Reach"},
	"st_hunter": {"zh": "猎手", "en": "hunter"},
	"st_anchor": {"zh": "委托", "en": "commission"},
	"st_special": {"zh": "特殊", "en": "special"},
	"st_no_candidate": {"zh": "无可变", "en": "nothing else"},
	"st_unreachable": {"zh": "走不到", "en": "no road"},
	"st_off_list": {"zh": "不在本题", "en": "not here"},
	"st_walking": {"zh": "已出发", "en": "set off"},
	"st_no_uses": {"zh": "没次数", "en": "no uses"},
	"st_pending": {"zh": "先定结果", "en": "settle first"},
	"st_other": {"zh": "不能改", "en": "closed"},
	"g_pending": {"zh": "揭晓的两种：选一个（不能退回原类）", "en": "Two revealed: pick one (no way back to the old type)"},
	"k_take": {"zh": "采用%s", "en": "Take %s"},
	"k_end": {"zh": "结束规划，出发", "en": "Done planning, set off"},
	"k_step": {"zh": "走一步 → %d 号", "en": "Step → %d"},
	"k_back_step": {"zh": "退一步 → %d 号", "en": "Back → %d"},
	"k_walk": {"zh": "走完路线", "en": "Walk to the end"},
	"k_confirm": {"zh": "确认改星", "en": "Change"},
	"k_cancel": {"zh": "撤销选点", "en": "Undo pick"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"why_off_list": {"zh": "本题只改 %s 号；这一处按原规则可以改，只是不在题内", "en": "This trial changes only %s; by the rules this point may be changed, it is just not part of the trial"},
	"why_walking": {"zh": "已经出发：本题只在起点改星，这是演练的限制，正式出征路上也能改；重试从起点再来", "en": "You have set off: this trial changes stars only at the start, a limit of the practice (a real run can change them on the way); retry to start again"},
	"why_planning": {"zh": "先结束规划再走", "en": "Finish planning first"},
	"why_no_pick": {"zh": "先选一个点", "en": "Pick a point first"},
	"why_no_draft": {"zh": "没有未确认的选点可撤；揭晓的结果不能撤回", "en": "No unconfirmed pick to undo; a revealed result stays"},
	"why_stale": {"zh": "选点已经变了，按现在的选点再确认", "en": "The pick has changed; confirm the one shown now"},
	"why_route_end": {"zh": "路线到头了", "en": "The route ends here"},
	"why_route_start": {"zh": "已经在起点", "en": "At the start already"},
	"p_none": {"zh": "还没选点。看一处不扣，确认才扣 1 次并立刻揭晓", "en": "No point picked. Looking costs nothing; a confirm spends one use and reveals at once"},
	"p_head": {"zh": "%d 号 · %s · %d 边", "en": "%d · %s · %d edge(s)"},
	"p_chance": {"zh": "%s %d/%d（%d%%）", "en": "%s %d/%d (%d%%)"},
	"p_chances": {"zh": "可能变成：%s", "en": "May become: %s"},
	"p_out": {"zh": "不在表里：%s", "en": "Out of the table: %s"},
	"o_same": {"zh": "%s（原类）", "en": "%s (its own type)"},
	"o_adjacent": {"zh": "%s（邻接 %d 号%s）", "en": "%s (next to %d, a %s)"},
	"o_danger": {"zh": "%s（危险区）", "en": "%s (danger zone)"},
	"o_avoid": {"zh": "%s（已剔除）", "en": "%s (struck)"},
	"o_not_pool": {"zh": "%s（不从随机池出）", "en": "%s (not from the pool)"},
	"p_cost": {"zh": "确认扣 1 次（本章剩 %d → %d），立刻揭晓", "en": "A confirm spends one (left this chapter %d → %d) and reveals at once"},
	"r_applied": {"zh": "%d 号：%s → %s。本章还剩 %d 次", "en": "%d: %s → %s. Uses left this chapter: %d"},
	"r_two": {"zh": "%d 号（原为%s）揭晓：%s 或 %s，选一个。本章还剩 %d 次", "en": "%d (was %s) revealed: %s or %s, pick one. Uses left this chapter: %d"},
	"r_chosen": {"zh": "%d 号：%s → %s。本章还剩 %d 次", "en": "%d: %s → %s. Uses left this chapter: %d"},
	"r_fail": {"zh": "%d 号这次没有变，不扣次数", "en": "%d did not change this time; no use spent"},
	"r_repeat": {"zh": "同一次确认已经处理过：没有再扣，也没有再抽", "en": "This confirm was handled already: nothing spent or drawn again"},
	"c_head": {"zh": "原样对照（同一种子，不改，走完路线）", "en": "Against the original (same seed, no change, the whole route)"},
	"c_base": {"zh": "原样：首战 %d 号，余 %d 次，守成 %d 盾（记录第 %d 行）", "en": "Original: first fight at %d, %d use(s) left, %d shield (record line %d)"},
	"c_mine": {"zh": "本次：首战 %d 号，余 %d 次，守成 %d 盾（记录第 %d 行）", "en": "This run: first fight at %d, %d use(s) left, %d shield (record line %d)"},
	"c_cost": {"zh": "代价：用掉 %d 次改星，首战盾 %d → %d", "en": "Cost: %d use(s) spent, first-fight shield %d → %d"},
	"c_changed": {"zh": "本次改点：%s", "en": "Changed this run: %s"},
	"c_change": {"zh": "%d 号%s→%s", "en": "%d %s→%s"},
	"c_later": {"zh": "后续战：%d 号，余 %d 次，守成 %d 盾（每余一次 +%d）", "en": "Later fight: %d, %d use(s) left, %d shield (+%d a use left)"},
	"g_log": {"zh": "记录", "en": "Record"},
	"l_reveal": {"zh": "%d · %d 号揭晓：%s", "en": "%d · %d revealed: %s"},
	"l_apply": {"zh": "%d · %d 号：%s → %s，剩 %d 次", "en": "%d · %d: %s → %s, %d left"},
	"l_step": {"zh": "%d · %d → %d 号", "en": "%d · %d → %d"},
	"l_arrive": {"zh": "%d · 到达改过的 %d 号", "en": "%d · reached changed %d"},
	"l_fight": {"zh": "%d · %d 号开打%s：余 %d 次，守成 %d 盾", "en": "%d · fight at %d%s: %d left, %d shield"},
	"l_first": {"zh": "（首战）", "en": " (first)"},
	"l_fail": {"zh": "%d · %d 号没有变", "en": "%d · %d unchanged"},
	"v_plan": {"zh": "还没接敌：首战要走到才算", "en": "No fight yet: the first fight counts when it is met"},
	"v_early": {"zh": "过早接敌：首战在 %d 号，不是 %d 号", "en": "Too early: the first fight was at %d, not %d"},
	"v_still": {"zh": "仍过早：首战在 %d 号，不是 %d 号", "en": "Still too early: the first fight was at %d, not %d"},
	"v_short": {"zh": "缺盾：%d 号是首战，守成 %d 盾，还差 %d", "en": "Short of shield: %d was the first fight with %d shield, %d short"},
	"v_met": {"zh": "达标：%d 号是本章首战，守成 %d 盾", "en": "Met: %d was the chapter's first fight, with %d shield"},
	"v_practice": {"zh": "仅演练，不设目标 · %s", "en": "Practice only, no goal · %s"},
	"h_n": {"zh": "提示 %d/%d：", "en": "Hint %d/%d: "},
	"h_walk": {"zh": "首战要走到才知道：先结束规划，沿路线走一遍", "en": "The first fight is known only when met: finish planning and walk the route"},
	"h_where_early": {"zh": "首战落在 %d 号，比 %d 号早", "en": "The first fight came at %d, before %d"},
	"h_where_ok": {"zh": "首战落在 %d 号", "en": "The first fight was at %d"},
	"h_short": {"zh": "首战守成 %d 盾，要至少 %d，还差 %d", "en": "The first fight had %d shield, at least %d needed: %d short"},
	"h_enough": {"zh": "首战守成 %d 盾，够 %d", "en": "The first fight had %d shield, %d is enough"},
	"h_rule": {"zh": "守成：本章首战每余一次改星 +%d 盾，之后每战每余一次 +%d", "en": "Hold Fast: the chapter's first fight gets +%d shield a use left, later fights +%d a use left"},
	"x_and": {"zh": "、", "en": ", "},
	"x_none": {"zh": "无", "en": "none"},
	"x_arrow": {"zh": " → ", "en": " → "},
}

var trial: P07TrialStar = null
var goal_open := false
## The last confirm's answer and the result chosen after it (cleared by a new sample, a retry)
var result: Dictionary = {}
var refused: Dictionary = {}
var hint_level := 0
var sample_keys: Dictionary = {}
## node id → its key
var point_keys: Dictionary = {}
var choice_keys: Array = []
var try_key: Button = null
var end_key: Button = null
var step_key: Button = null
var back_step_key: Button = null
var walk_key: Button = null
var confirm_key: Button = null
var cancel_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var map_view: P07TrialStarMap = null
var on_close := Callable()
## The request id of the last confirm sent (a second callback with it changes nothing)
var last_req := ""
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _hint_tail: Label = null
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at [param at] (a sample of [constant P07TrialStar.ORDER]); [param kept]: a trial kept from a
## window closed before ([method P07TrialStar.save]). Focus goes back on close.
static func open(host: Node, at: String = P07TrialStar.S_STD, kept: Dictionary = {}) -> P07TrialStarWindow:
	if host == null:
		return null
	var w := P07TrialStarWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(at, kept)
	return w


func start(at: String, kept: Dictionary = {}) -> void:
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
	confirm_key = UiTheme.make_stone_button(tx("k_confirm"), func(): confirm())
	cancel_key = UiTheme.make_stone_button(tx("k_cancel"), undo_pick)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [confirm_key, cancel_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	if not kept.is_empty() and int(kept.get("v", 0)) == P07TrialStar.V:
		trial = P07TrialStar.load_back(kept)
		result = trial.last.duplicate(true)
	else:
		trial = P07TrialStar.fresh(at if at in P07TrialStar.ORDER else P07TrialStar.S_STD)
	_refresh()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := first_point_key()
	if first != null:
		first.grab_focus()
	else:
		confirm_key.grab_focus()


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


static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


func sample() -> String:
	return trial.sample


func first_point_key() -> Button:
	for id in trial.shown():
		var k := point_keys.get(int(id), null) as Button
		if k != null:
			return k
	return null


#region actions
## A new sample or a retry: no result, refusal or hint belongs to it
func _changed() -> void:
	result = {}
	refused = {}
	hint_level = 0
	last_req = ""
	_refresh()


## Apply an operation's answer: a refusal is shown on top and changes nothing. A change clears the hints
func _take(r: Dictionary, what: Dictionary = {}) -> bool:
	if not bool(r["ok"]):
		refused = what.duplicate()
		refused["why"] = String(r["why"])
		_refresh()
		return false
	refused = {}
	hint_level = 0
	_refresh()
	return true


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialStar.ORDER or at == sample():
		return
	trial.switch(at)
	_changed()
	_anchor = sample_keys.get(at, null)


## A press on a point: pick it (a refused one says why and changes nothing)
func press_point(id: int) -> bool:
	if _closed:
		return false
	var ok := _take(trial.pick(id), {"id": id})
	_anchor = point_keys.get(id, null)
	return ok


func undo_pick() -> void:
	if _closed:
		return
	_take(trial.cancel())


## [Change]: the request id follows the pick, so a second callback for the same press changes nothing
func confirm(req: String = "") -> Dictionary:
	if _closed:
		return {}
	var id := req if req != "" else "pick-%d" % trial.ver
	var ask := {"id": id}
	if req == "":
		ask["ver"] = trial.ver
	var r := trial.confirm(ask)
	if not bool(r["ok"]) and String(r["why"]) == P07StarRerollPractice.X_BUILD:
		result = {"id": trial.draft, "fail": true}
	if not _take(r):
		return {}
	last_req = id
	result = (r["res"] as Dictionary).duplicate(true)
	_refresh()
	return result


func take(i: int) -> void:
	if _closed:
		return
	if _take(trial.choose(i)):
		result = trial.last.duplicate(true)
		_refresh()
	_anchor = choice_keys[i] if i < choice_keys.size() else null


func end_plan() -> void:
	if _closed:
		return
	_take(trial.end_plan())
	_anchor = step_key


func step() -> void:
	if _closed:
		return
	_take(trial.step())
	_anchor = step_key


func back_step() -> void:
	if _closed:
		return
	_take(trial.back())
	_anchor = back_step_key


func walk_all() -> void:
	if _closed:
		return
	_take(trial.walk_all())
	_anchor = walk_key


func reset() -> void:
	if _closed:
		return
	trial.reset()
	_changed()
	_anchor = reset_key


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialStar.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialStar.HINT_MAX:
		return false
	return not trial.hint(hint_level + 1).is_empty()


## What the window keeps for a reopen
func keep_state() -> Dictionary:
	return trial.save()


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
static func type_name(t: Variant) -> String:
	return CW.type_name(t)


func why_text(why: String) -> String:
	if why == P07TrialStar.X_OFF:
		return tx("why_off_list") % choice_word()
	if TEXT.has("why_" + why):
		return tx("why_" + why)
	return CW.why_text(why)


## The trial's points as a word: "1、6" / "1, 6"
func choice_word() -> String:
	var parts: Array = []
	for id in trial.choices():
		parts.append(str(int(id)))
	return _join(parts)


func _join(parts: Array) -> String:
	return tx("x_and").join(PackedStringArray(parts)) if not parts.is_empty() else tx("x_none")


## Above the points: chapter, uses, where you stand, planning or walking, the route as it stands
func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var p := trial.practice
	out.append(tx("f_status") % [p.chapter(), trial.left(), R.PER_CHAPTER, trial.here()])
	out.append(tx("f_plan") if trial.phase == P07TrialStar.PH_PLAN else tx("f_walk"))
	var stops: Array = []
	for id in trial.route():
		var n := p.graph().get_node(int(id))
		stops.append(tx("route_node") % [int(id), type_name(NodeEvents.effective_type(n))])
	out.append(tx("f_route") % tx("x_arrow").join(PackedStringArray(stops)))
	return out


## Below the keys: the cards held and what the sample is for
func more_lines() -> Array[String]:
	var out: Array[String] = []
	for c in trial.practice.held():
		out.append(tx("f_card") % [CW.card_name(c), CW.card_rule(c)])
	if TEXT.has("n_" + sample()):
		var note := tx("n_" + sample())
		if sample() == P07TrialStar.S_TWO:
			note = note % CW.card_name(K.S1)
		elif sample() == P07TrialStar.S_FAIL:
			note = note % CW.card_name(K.S2)
		out.append(note)
	return out


## A point key's text: number, type and a short word (the edges come with a look, the full reason with a refusal)
func point_text(row: Dictionary) -> String:
	var id := int(row["id"])
	var ch: Dictionary = row["changed"]
	if not ch.is_empty():
		return tx("pt_changed") % [id, type_name(ch["from"]), type_name(ch["to"])]
	var why := String(row["why"])
	var word := tx("st_ok") if why == "" else (tx("st_" + why) if TEXT.has("st_" + why) else tx("st_other"))
	return tx("pt") % [id, type_name(row["type"]), word]


## The picked point: what it may become with the real denominator, what is out and why, the cost
func pick_lines() -> Array[String]:
	var out: Array[String] = []
	if trial.phase != P07TrialStar.PH_PLAN:
		return out
	if trial.draft < 0:
		out.append(tx("p_none"))
		return out
	var lk := trial.look(trial.draft)
	out.append(tx("p_head") % [int(lk["id"]), type_name(lk["from"]), int(lk["dist"])])
	var parts: Array = []
	for row in lk["chances"]:
		parts.append(tx("p_chance") % [type_name(row[0]), int(row[1]), int(row[2]), roundi(100.0 * float(row[1]) / maxf(1.0, float(row[2])))])
	out.append(tx("p_chances") % _join(parts))
	var gone: Array = []
	for o in lk["out"]:
		var ty := type_name(o["type"])
		match String(o["why"]):
			P07TrialStar.O_ADJACENT:
				var nb := trial.practice.graph().get_node(int(o["by"]))
				gone.append(tx("o_adjacent") % [ty, int(o["by"]), type_name(NodeEvents.effective_type(nb))])
			_:
				gone.append(tx("o_" + String(o["why"])) % ty)
	if not gone.is_empty():
		out.append(tx("p_out") % _join(gone))
	out.append(tx("p_cost") % [trial.left(), trial.left() - 1])
	return out


func result_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var id := int(result.get("id", -1))
	if bool(result.get("fail", false)):
		out.append(tx("r_fail") % id)
		return out
	var types: Array = result.get("types", [])
	var from := String(result.get("from", ""))
	if result.has("chosen"):
		out.append(tx("r_chosen") % [id, type_name(from), type_name(result["chosen"]), trial.left()])
	elif types.size() >= 2 and bool(result.get("pending", false)):
		out.append(tx("r_two") % [id, type_name(from), type_name(types[0]), type_name(types[1]), int(result["left"])])
	elif not types.is_empty():
		out.append(tx("r_applied") % [id, type_name(from), type_name(types[0]), int(result["left"])])
	if bool(result.get("repeat", false)):
		out.append(tx("r_repeat"))
	return out


## The original run against this one, the changes, later fights (only once this run met a fight)
func compare_lines() -> Array[String]:
	var out: Array[String] = []
	var j := trial.judge()
	var first: Dictionary = j["first"]
	if first.is_empty():
		return out
	var b: Dictionary = j["base"]
	out.append(tx("c_head"))
	if not b.is_empty():
		out.append(tx("c_base") % [int(b["id"]), int(b["left"]), int(b["shield"]), int(b["ref"]) + 1])
	out.append(tx("c_mine") % [int(first["id"]), int(first["left"]), int(first["shield"]), int(first["ref"]) + 1])
	out.append(tx("c_cost") % [int((j["diff"] as Dictionary).get("uses", 0)), int((j["diff"] as Dictionary).get("shield_from", 0)), int(first["shield"])])
	var ch: Array = []
	for c in j["changed"]:
		ch.append(tx("c_change") % [int(c["id"]), type_name(c["from"]), type_name(c["to"])])
	out.append(tx("c_changed") % _join(ch))
	for l in j["later"]:
		out.append(tx("c_later") % [int(l["id"]), int(l["left"]), int(l["shield"]), int(K.NUMBERS["p3_later"])])
	return out


func log_lines() -> Array[String]:
	var out: Array[String] = []
	var lines: Array = trial.practice.record.get("log", [])
	for k in lines.size():
		var l: Dictionary = lines[k]
		var no := k + 1
		match String(l.get("act", "")):
			"reveal":
				var names: Array = []
				for ty in l["types"]:
					names.append(type_name(ty))
				out.append(tx("l_reveal") % [no, int(l["id"]), _join(names)])
			"apply":
				out.append(tx("l_apply") % [no, int(l["id"]), type_name(l["from"]), type_name(l["to"]), int(l["left"])])
			"step":
				out.append(tx("l_step") % [no, int(l["from"]), int(l["to"])])
			"arrive_changed":
				out.append(tx("l_arrive") % [no, int(l["id"])])
			"fight":
				out.append(tx("l_fight") % [no, int(l["id"]), tx("l_first") if bool(l["first"]) else "", int(l["left"]), int(l["shield"])])
			"fail":
				out.append(tx("l_fail") % [no, int(l["id"])])
	return out.slice(maxi(0, out.size() - LOG_LINES))


func verdict_line() -> String:
	if not goal_open:
		return ""
	var j := trial.judge()
	var line := tx("v_plan")
	match String(j["state"]):
		P07TrialStar.V_EARLY:
			line = (tx("v_early") if (j["changed"] as Array).is_empty() else tx("v_still")) % [int(j["node"]), P07TrialStar.GOAL_NODE]
		P07TrialStar.V_SHORT:
			line = tx("v_short") % [int(j["node"]), int(j["shield"]), int(j["short"])]
		P07TrialStar.V_MET:
			line = tx("v_met") % [int(j["node"]), int(j["shield"])]
	return line if bool(j["goal"]) else tx("v_practice") % line


func refused_line() -> String:
	if refused.is_empty():
		return ""
	return tx("n_refused") % why_text(String(refused["why"]))


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	if hint_level <= 0:
		return out
	for raw in trial.hint(hint_level):
		var h: Dictionary = raw
		var text := tx("h_" + String(h["code"]))
		var args: Array = h["args"]
		if not args.is_empty():
			text = text % args
		out.append((tx("h_n") % [int(h["level"]), P07TrialStar.HINT_MAX]) + text)
	return out


func goal_line() -> String:
	if not trial.goal():
		return tx("goal_none")
	if UiText.lang == "en":
		return tx("goal") % [P07TrialStar.GOAL_NODE, P07TrialStar.NEED, CW.card_name(K.P3)]
	return tx("goal") % [P07TrialStar.GOAL_NODE, CW.card_name(K.P3), P07TrialStar.NEED]


## Every line on the left / right, in order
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


func _toggle(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	point_keys.clear()
	choice_keys.clear()
	end_key = null
	step_key = null
	back_step_key = null
	walk_key = null
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var mains := _flow(_list, "Samples")
	for s in P07TrialStar.MAIN:
		var at := String(s)
		sample_keys[at] = _toggle(mains, tx("s_" + at), at == sample(), func(): pick_sample(at))
	_line_in(_list, tx("g_contrast"), 15, DIM)
	var others := _flow(_list, "Contrasts")
	for s in P07TrialStar.ORDER:
		var at := String(s)
		if at in P07TrialStar.MAIN:
			continue
		sample_keys[at] = _toggle(others, tx("s_" + at), at == sample(), func(): pick_sample(at))
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, goal_line(), 16, GOLD)
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("g_points") % choice_word() if trial.goal() or sample() == P07TrialStar.S_TWO else tx("g_points_any"), 17, GOLD)
	var flow := _flow(_list, "Points")
	for raw in trial.rows():
		var row: Dictionary = raw
		var id := int(row["id"])
		point_keys[id] = _toggle(flow, point_text(row), bool(row["picked"]), press_point.bind(id))
	var w := trial.practice.pending()
	if not w.is_empty():
		_line_in(_list, tx("g_pending"), 16, GOLD)
		var pick_row := _flow(_list, "Pending")
		var types: Array = w.get("types", [])
		for i in types.size():
			var b := UiTheme.make_stone_button(tx("k_take") % type_name(types[i]), take.bind(i))
			pick_row.add_child(b)
			choice_keys.append(b)
	var walk := _flow(_list, "Walk")
	if trial.phase == P07TrialStar.PH_PLAN:
		end_key = UiTheme.make_stone_button(tx("k_end"), end_plan)
		walk.add_child(end_key)
	else:
		var i := trial.at_index()
		var r := trial.route()
		if i >= 0 and i < r.size() - 1:
			step_key = UiTheme.make_stone_button(tx("k_step") % int(r[i + 1]), step)
			walk.add_child(step_key)
			walk_key = UiTheme.make_stone_button(tx("k_walk"), walk_all)
			walk.add_child(walk_key)
		if i > 0:
			back_step_key = UiTheme.make_stone_button(tx("k_back_step") % int(r[i - 1]), back_step)
			walk.add_child(back_step_key)
	for line in more_lines():
		_line_in(_list, line, 15, INK)


func _refresh_right() -> void:
	_clear(_right)
	var no := refused_line()
	if no != "":
		_line_in(_right, no, 15, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(trial.judge()["met"]) else GOLD)
	map_view = P07TrialStarMap.new()
	map_view.show_trial(trial)
	_right.add_child(map_view)
	for line in pick_lines():
		_line_in(_right, line, 15, INK)
	var res := result_lines()
	for k in res.size():
		_line_in(_right, res[k], 16 if k == 0 else 15, GOLD if k == 0 else INK)
	var cmp := compare_lines()
	for k in cmp.size():
		_line_in(_right, cmp[k], 15, DIM if k == 0 else INK)
	var logs := log_lines()
	if not logs.is_empty():
		_line_in(_right, tx("g_log"), 15, DIM)
		for line in logs:
			_line_in(_right, line, 14, DIM)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	if confirm_key == null:
		return
	confirm_key.disabled = _closed or trial.phase != P07TrialStar.PH_PLAN
	cancel_key.disabled = trial.draft < 0
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or _closed:
		return
	var focus := gui_get_focus_owner()
	var focus_name := String(focus.get_meta("key", "")) if is_instance_valid(focus) and focus.has_meta("key") else ""
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	for id in point_keys:
		(point_keys[id] as Button).set_meta("key", "point:%d" % int(id))
	for at in sample_keys:
		(sample_keys[at] as Button).set_meta("key", "sample:" + String(at))
	for i in choice_keys.size():
		(choice_keys[i] as Button).set_meta("key", "take:%d" % i)
	try_key.set_meta("key", "try")
	for pair in [[end_key, "end"], [step_key, "step"], [back_step_key, "back_step"], [walk_key, "walk"]]:
		if pair[0] != null:
			(pair[0] as Button).set_meta("key", String(pair[1]))
	if focus_name != "":
		var again := find_key(focus_name)
		if again == null and (focus_name in ["end", "step", "walk", "back_step"] or focus_name.begins_with("take:")):
			again = _walk_fallback()
		if again != null:
			again.grab_focus()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


## Where focus goes when the walking key it was on is gone (the planning ended, the route ended, a pair was settled)
func _walk_fallback() -> Button:
	for k in [step_key, walk_key, back_step_key, end_key]:
		if k != null:
			return k
	return first_point_key()


## A key on the left by its name ("point:1", "sample:standard", "take:0", "try", "end", "step", "back_step", "walk")
func find_key(nm: String) -> Button:
	if nm.begins_with("point:"):
		return point_keys.get(int(nm.substr(6)), null) as Button
	if nm.begins_with("sample:"):
		return sample_keys.get(nm.substr(7), null) as Button
	if nm.begins_with("take:"):
		var i := int(nm.substr(5))
		return choice_keys[i] as Button if i < choice_keys.size() else null
	match nm:
		"try":
			return try_key
		"end":
			return end_key
		"step":
			return step_key
		"back_step":
			return back_step_key
		"walk":
			return walk_key
	return null


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if is_instance_valid(_reveal) and _reveal.is_inside_tree():
		scroll_of(_right).ensure_control_visible(_reveal)
	var sc := scroll_of(_list)
	var focus := gui_get_focus_owner()
	if is_instance_valid(focus) and sc.is_ancestor_of(focus):
		sc.ensure_control_visible(focus)
	elif is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
