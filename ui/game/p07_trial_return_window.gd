## P07-T10 scavenger's way back window ("拾荒者返程，最多多花一点时间"). Marked "practice only". Left: the sample, the
## known conditions (both cards held, the walk so far, where the way back ends), the L2-08 sample map as a little board
## (press a place next to you to step there; with [Walk on] pressed, press any reached place or its neighbour to walk
## there in one go), where you stand, time left and what the shortest way to the end still costs, this chapter's finds,
## the chance on the return spot (35%, 50% with the pocket) without revealing the roll; [Turn out pockets] sets 07S4
## for the next judgement (pays then), [Cancel] takes it back; after an empty return [Look again] pays 1 for one more
## try at 20%, [Let it be] pays nothing. [Try it] opens the goal. Right, once you stand on the end: the plain way and
## yours side by side (common road, extra time, time left, judgements, second tries, what was found, where it lies, this
## chapter's finds), the real reasons (no chance / not found / over time, several at once), then (goal open) met or
## not. [Hint] adds one level (the chance and the spare time; then before vs after the miss). [Retry] the same start,
## [Undo] the last act, [Back] (focus goes back to the opener). Nothing is saved.
class_name P07TrialReturnWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const LINE := Color("b9ab92")
## The least size of a place key and the gap around it (the keys grow with their text; the board shrinks to fit)
const KEY := Vector2(56, 44)
const GAP := Vector2(42, 18)

const TEXT := {
	"title": {"zh": "拾荒者返程 · 最多多花一点时间（演练）", "en": "Scavenger's way back · at most one more time (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · L2-08 样本图，本地随机",
		"en": "Practice only · no score, reward or discovery · L2-08 sample map, local rolls"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"late": {"zh": "首判 35%～50%", "en": "First roll 35–50%"},
	"wait": {"zh": "首判过半、重判中", "en": "First over 50%, second hits"},
	"dry": {"zh": "两次都不中", "en": "Both miss"},
	"lucky": {"zh": "原样直接找到", "en": "Found plainly"},
	"third": {"zh": "本章已中 2 次", "en": "Two finds already"},
	"full": {"zh": "本章已满 3 次", "en": "Three finds already"},
	"empty": {"zh": "空池", "en": "Empty pool"},
	"tight": {"zh": "时间刚够", "en": "Just enough time"},
	"known": {"zh": "已知：你是拾荒者，带着%s和%s。本章已从起点走过 %s，现在在 %s，要走回撤离点 %s。这一段开始时还剩 %s 点时间。",
		"en": "Known: you are the scavenger holding %s and %s. This chapter you walked %s from the start; you stand at %s and head back to the exit %s. %s time left at the start of this stretch."},
	"rule_judge": {"zh": "回头捡：本章第一次步行回到走过的普通点判一次，%s%%，本章最多找到 %s 次；判过的点不再判。",
		"en": "Pick it up on the way back: the first walking return to a reached plain place this chapter is judged once at %s%%; at most %s finds a chapter; a judged place is not judged again."},
	"rule_pocket": {"zh": "%s：判定前花 %s 点时间，这一次 %s%% 变 %s%%；本章已满不能用。",
		"en": "%s: before the judgement pay %s time, this one goes from %s%% to %s%%; not once the chapter is full."},
	"rule_again": {"zh": "%s：落空后花 %s 点时间，再试一次 %s%%，只一次；命中就不会出现。",
		"en": "%s: after an empty return pay %s time for one more try at %s%%, once; not offered after a find."},
	"legend": {"zh": "金框 = 你在这里 · 圆点 = 走过 · 虚线 = 传送路（不算步行）", "en": "Framed = you · dot = reached · dashed = portal road (not walking)"},
	"k_walk": {"zh": "连续行走", "en": "Walk on"},
	"k_on": {"zh": "继续走", "en": "Go on"},
	"k_stop": {"zh": "停下", "en": "Stop"},
	"x_at": {"zh": "你在 %s · 剩余时间 %s · 走回终点最少还要 %s · 本章已找到 %s / %s 次",
		"en": "At %s · %s time left · the end needs at least %s more · finds this chapter %s / %s"},
	"spot_open": {"zh": "%s 号点：本章第一次走回来会判一次（%s%%）", "en": "Place %s: walking back to it this chapter is judged once (%s%%)"},
	"spot_full": {"zh": "%s 号点：本章已找到 %s 次，走回去也不再判", "en": "Place %s: %s finds this chapter already, walking back is not judged"},
	"spot_hit": {"zh": "%s 号点已判：找到了", "en": "Place %s judged: found"},
	"spot_miss": {"zh": "%s 号点已判：没找到", "en": "Place %s judged: nothing"},
	"spot_empty": {"zh": "%s 号点已判：命中了，但这里没有能找到的东西", "en": "Place %s judged: a hit, but nothing here can be found"},
	"spot_wait": {"zh": "%s 号点：落空了，等你决定", "en": "Place %s: empty, your call"},
	"g_pocket": {"zh": "事前", "en": "Before"},
	"k_arm": {"zh": "翻口袋", "en": "Turn out pockets"},
	"k_disarm": {"zh": "取消翻口袋", "en": "Cancel"},
	"armed": {"zh": "已准备翻口袋：下次判定时付 %s，判定 %s%%", "en": "Pockets ready: the next judgement pays %s, at %s%%"},
	"g_again": {"zh": "落空后", "en": "After a miss"},
	"ask_again": {"zh": "这次没找到。再找一遍：付 %s 点，再试 %s%%；不找不花。", "en": "Nothing this time. Look again: pay %s for one more try at %s%%; letting it be costs nothing."},
	"k_again": {"zh": "再找一遍", "en": "Look again"},
	"k_pass": {"zh": "算了", "en": "Let it be"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：走到撤离点，这一段里至少真正找到一次新东西，并且比原样多花的时间不超过 %s。旧地面物、捡起和上一章的收获都不算。",
		"en": "Goal: reach the exit, really find something new at least once on this stretch, and spend at most %s more time than as it is. Old ground items, pick-ups and last chapter's finds do not count."},
	"k_retry": {"zh": "原条件重试", "en": "Retry"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "走到撤离点 %s 后，这里并排列出原样（只付路费、落空就算了）和你的做法。", "en": "Reach the exit %s: the plain way (road only, an empty return let be) and yours show here side by side."},
	"c_what": {"zh": "", "en": ""},
	"c_base": {"zh": "原样", "en": "As it is"},
	"c_mine": {"zh": "你的做法", "en": "Yours"},
	"r_fee": {"zh": "共同路费", "en": "Common road"},
	"r_extra": {"zh": "额外耗时", "en": "Extra time"},
	"r_left": {"zh": "到达时剩余", "en": "Time left"},
	"r_judges": {"zh": "判定次数", "en": "Judgements"},
	"r_agains": {"zh": "再找一遍", "en": "Looked again"},
	"r_found": {"zh": "这一段找到", "en": "Found here"},
	"r_where": {"zh": "落在", "en": "Lies at"},
	"r_hits": {"zh": "本章已找到", "en": "Finds this chapter"},
	"none": {"zh": "无", "en": "none"},
	"ground": {"zh": "%s 号点地面", "en": "ground of %s"},
	"w_no_chance": {"zh": "无机会：%s", "en": "No chance: %s"},
	"w_not_found": {"zh": "未找到：%s", "en": "Not found: %s"},
	"w_over": {"zh": "超时：多花 %s，上限 %s", "en": "Over time: %s more, the limit is %s"},
	"why_full": {"zh": "本章已找到 %s 次", "en": "%s finds this chapter already"},
	"why_judged": {"zh": "这里本章判过了", "en": "judged here already this chapter"},
	"why_other": {"zh": "这一段没有走回普通点", "en": "no walking return to a plain place on this stretch"},
	"why_miss": {"zh": "判了 %s 次都落空", "en": "judged %s times, all empty"},
	"why_empty": {"zh": "命中了，但池里没有能找到的东西", "en": "a hit, but the pool holds nothing to find"},
	"v_met": {"zh": "达成：到了撤离点，找到 %s 件，多花 %s ≤ %s。", "en": "Met: at the exit, %s found, %s more ≤ %s."},
	"v_not": {"zh": "还差：见上面的原因。", "en": "Not yet: see the reasons above."},
	"r_no_road": {"zh": "从这里走不到那里", "en": "No road from here"},
	"r_no_time": {"zh": "时间不足：这样做之后走不回终点", "en": "Not enough time: after this the end is out of reach"},
	"r_pending": {"zh": "先决定这次落空：再找一遍还是算了", "en": "Decide on the empty return first: look again or let it be"},
	"r_no_pending": {"zh": "现在没有落空等你决定", "en": "No empty return is waiting"},
	"r_armed": {"zh": "已经准备好翻口袋了", "en": "Pockets are ready already"},
	"r_not_armed": {"zh": "还没准备翻口袋", "en": "Pockets are not set"},
	"r_full": {"zh": "本章已找到 3 次，翻口袋不能用", "en": "Three finds this chapter: no pockets"},
	"r_at_end": {"zh": "已经到了终点；撤销或原条件重试后再走", "en": "At the end already; undo or retry to go on"},
	"r_no_act": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_no_walk": {"zh": "现在没有走到一半的路", "en": "No walk under way"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_chance": {"zh": "这段路上有一次机会：%s 号点是本章第一次走回来的普通点，原样 %s%%。", "en": "One chance on this stretch: place %s is this chapter's first walking return, %s%% as it is."},
	"h_full": {"zh": "本章已经找到 %s 次，这段路上没有机会。", "en": "%s finds this chapter already: no chance on this stretch."},
	"h_spare": {"zh": "最短的路要 %s 点时间，你还能多支配 %s 点。", "en": "The shortest way takes %s time; %s more is yours to spend."},
	"h_no_spare": {"zh": "最短的路要 %s 点时间，正好用完，没有可多花的（%s）。", "en": "The shortest way takes %s time, all you have; nothing spare (%s)."},
	"h_pocket": {"zh": "翻口袋是事前花 %s，把这一次从 %s%% 提到 %s%%，不管中没中都付。", "en": "Pockets is paying %s before: this one goes from %s%% to %s%%, paid hit or miss."},
	"h_again": {"zh": "再找一遍是落空后才花 %s，再试 %s%%；先找到了就不用花。", "en": "Looking again is paying %s only after a miss, %s%% more; a find first costs nothing."},
	"h_both": {"zh": "两样都用最多多花 %s，目标只许多花 %s。", "en": "Both together cost up to %s more; the goal allows %s."},
}
const TYPES := {
	"spawn": {"zh": "起点", "en": "Start"}, "search": {"zh": "搜索", "en": "Search"}, "battle": {"zh": "战斗", "en": "Fight"},
	"event": {"zh": "事件", "en": "Event"}, "rest": {"zh": "休息", "en": "Rest"}, "chest": {"zh": "宝箱", "en": "Chest"},
	"extract": {"zh": "撤离", "en": "Exit"}, "shop": {"zh": "商店", "en": "Shop"},
}

var trial: Dictionary = {}
var message := ""
var walk_mode := false
var place_keys: Dictionary = {}
var sample_keys: Dictionary = {}
var walk_key: Button = null
var on_key: Button = null
var stop_key: Button = null
var arm_key: Button = null
var disarm_key: Button = null
var again_key: Button = null
var pass_key: Button = null
var try_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _board: Control = null
var _snap: Dictionary = {}
var _res: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _cell := KEY + GAP


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample: String = T.S_LATE, room := Vector2.ZERO) -> P07TrialReturnWindow:
	if host == null:
		return null
	var w := P07TrialReturnWindow.new()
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
## Apply a core op: on a refusal the trial stays and the reason shows; [param anchor] names the key to keep in view
## (read after the rebuild): "place:<id>", "arm", "again", "sample:<id>", "try", "walk"
func _apply(r: Dictionary, anchor := "") -> bool:
	if _closed:
		return false
	if bool(r["ok"]):
		trial = r["trial"]
		message = ""
	else:
		message = reason(String(r["why"]))
	_refresh()
	_anchor = _msg_label if _msg_label != null else _key_of(anchor)
	return bool(r["ok"])


func _key_of(anchor: String) -> Control:
	var parts := anchor.split(":", true, 1)
	match parts[0]:
		"place":
			return place_keys.get(int(parts[1]), null)
		"arm":
			return arm_key
		"again":
			return again_key if again_key != null else place_keys.get(int(_snap.get("here", T.START)), null)
		"sample":
			return sample_keys.get(parts[1], null)
		"try":
			return try_key
		"walk":
			return walk_key
	return null


## Press a place: a step to a neighbour, or (walk mode) a walk there in one go
func press_place(id: int) -> bool:
	var nbs: Array = (_snap.get("moves", []) as Array).map(func(m): return int(m["to"]))
	if walk_mode and not nbs.has(id):
		return _apply(T.walk(trial, id), "place:%d" % id)
	return _apply(T.step(trial, id), "place:%d" % id)


func toggle_walk() -> void:
	walk_mode = not walk_mode
	_refresh()
	_anchor = walk_key


func walk_on() -> bool:
	return _apply(T.walk_on(trial), "walk")


func stop_walk() -> bool:
	return _apply(T.stop(trial), "walk")


func arm() -> bool:
	return _apply(T.arm(trial), "arm")


func disarm() -> bool:
	return _apply(T.disarm(trial), "arm")


func again() -> bool:
	return _apply(T.again(trial), "again")


func pass_again() -> bool:
	return _apply(T.pass_again(trial), "again")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial))


func pick_sample(id: String) -> bool:
	if id == String(trial["sample"]):
		return false
	return _apply(T.change_sample(trial, id), "sample:" + id)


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
	return not bool(_res.get("met", false))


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
static func card(id: String) -> String:
	var zh := {"07S4": "翻口袋", "07S2": "再找一遍"}
	var en := {"07S4": "Turn out pockets", "07S2": "Look again"}
	return "【%s】" % zh.get(id, id) if lang() == "zh" else String(en.get(id, id))


static func pct(f: float) -> String:
	return str(roundi(f * 100.0))


static func reason(why: String) -> String:
	var key := "r_" + why
	return tx(key) if TEXT.has(key) else why


static func item_name(id: String) -> String:
	var def := M.items().get_def(StringName(id))
	return Names.of(def, lang()) if def != null else id


func snapshot() -> Dictionary:
	return _snap


func result() -> Dictionary:
	return _res


func known_lines() -> Array[String]:
	var out: Array[String] = []
	var path := " → ".join(PackedStringArray([str(M.start_id())] + T.PRELUDE.map(func(x): return str(x))))
	out.append(tx("known") % [card("07S4"), card("07S2"), path, str(T.START), str(T.END), str(T.left0(String(trial["sample"])))])
	out.append(tx("rule_judge") % [pct(R.CHANCE), str(R.MAX_HITS)])
	out.append(tx("rule_pocket") % [card("07S4"), str(T.PAY), pct(R.CHANCE), pct(R.POCKET_CHANCE)])
	out.append(tx("rule_again") % [card("07S2"), str(T.PAY), pct(R.AGAIN_CHANCE)])
	return out


## Which place is what: "0 起点 · 1 搜索 · ..."
func type_line() -> String:
	var parts: PackedStringArray = []
	for n in M.NODES:
		parts.append("%d %s" % [int(n[0]), UiText.pick(TYPES.get(String(n[1]), {}), String(n[1]))])
	return " · ".join(parts)


func at_line() -> String:
	return tx("x_at") % [str(int(_snap["here"])), str(int(_snap["left"])), str(int(_snap["fee_left"])), str(int(_snap["hits"])), str(int(_snap["max_hits"]))]


func spot_line() -> String:
	var s := str(T.SPOT)
	var jr: Dictionary = _snap["judged"]
	if String(_snap["pending"]) == "again":
		return tx("spot_wait") % s
	if not jr.is_empty():
		match String(jr.get("result", "")):
			"hit":
				return tx("spot_hit") % s
			"empty":
				return tx("spot_empty") % s
			_:
				return tx("spot_miss") % s
	if String(_snap["spot"]) == "full":
		return tx("spot_full") % [s, str(int(_snap["hits"]))]
	return tx("spot_open") % [s, pct(float(_snap["chance"]))]


func found_text(side: Dictionary) -> String:
	var names: PackedStringArray = []
	for f in side["found"]:
		names.append(item_name(String(f["id"])))
	return tx("none") if names.is_empty() else ("、" if lang() == "zh" else ", ").join(names)


func where_text(side: Dictionary) -> String:
	var at: PackedStringArray = []
	for f in side["found"]:
		var w := tx("ground") % str(int(f["node"])) if String(f["where"]).begins_with("ground:") else String(f["where"])
		if not at.has(w):
			at.append(w)
	return "—" if at.is_empty() else ("、" if lang() == "zh" else ", ").join(at)


## Rows of the side-by-side table: [label, as it is, yours]
func table_rows(r: Dictionary) -> Array:
	var b: Dictionary = r["base"]
	var m: Dictionary = r["mine"]
	return [
		[tx("r_fee"), str(int(r["fee"])), str(int(r["fee"]))],
		[tx("r_extra"), str(int(b["extra"])), str(int(m["extra"]))],
		[tx("r_left"), str(int(b["left"])), str(int(m["left"]))],
		[tx("r_judges"), str(int(b["judges"])), str(int(m["judges"]))],
		[tx("r_agains"), str(int(b["agains"])), str(int(m["agains"]))],
		[tx("r_found"), found_text(b), found_text(m)],
		[tx("r_where"), where_text(b), where_text(m)],
		[tx("r_hits"), "%d / %d" % [int(b["hits_chapter"]), R.MAX_HITS], "%d / %d" % [int(m["hits_chapter"]), R.MAX_HITS]],
	]


## The real reasons, several at once
func why_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var m: Dictionary = r["mine"]
	for g in r["gaps"]:
		match String(g):
			T.G_NO_CHANCE:
				var w := String(m["why_none"])
				var why := tx("why_full") % str(int(m["hits_chapter"])) if w == R.J_FULL else (tx("why_judged") if w == R.J_JUDGED else tx("why_other"))
				out.append(tx("w_no_chance") % why)
			T.G_NOT_FOUND:
				out.append(tx("w_not_found") % (tx("why_empty") if bool(m["empty"]) else tx("why_miss") % str(int(m["judges"]) + int(m["agains"]))))
			T.G_OVER:
				out.append(tx("w_over") % [str(int(r["extra"])), str(T.EXTRA_MAX)])
	return out


func verdict_line(r: Dictionary) -> String:
	if bool(r["met"]):
		return tx("v_met") % [str((r["mine"]["found"] as Array).size()), str(int(r["extra"])), str(T.EXTRA_MAX)]
	return tx("v_not")


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial, int(trial["hint"])):
		var h := raw as Dictionary
		var args: Array = (h["args"] as Array).map(func(x): return str(x))
		out.append(tx(String(h["key"])) % args)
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


## The map as a little board: every place is a key at its column and row; links drawn between them
func _make_board() -> Control:
	var cols := 1
	var rows := 1
	for n in M.NODES:
		cols = maxi(cols, int(n[2]) + 1)
		rows = maxi(rows, int(n[3]) + 1)
	var board := Control.new()
	board.name = "Board"
	board.set_meta("grid", Vector2(cols, rows))
	board.draw.connect(_draw_links.bind(board))
	place_keys.clear()
	var here := int(_snap["here"])
	for n in M.NODES:
		var id := int(n[0])
		var b := _key(str(id), func(): press_place(id))
		b.toggle_mode = true
		b.set_pressed_no_signal(id == here)
		b.custom_minimum_size = KEY
		board.add_child(b)
		place_keys[id] = b
	return board


## Once the keys are in the tree: one key size for all (the widest text), the cells around it, and the board scaled
## down to the column when it is wider (positions keep their meaning, only smaller)
func _fit_board() -> void:
	var key := KEY
	for b in place_keys.values():
		var m := (b as Control).get_combined_minimum_size()
		key = Vector2(maxf(key.x, m.x), maxf(key.y, m.y))
	_cell = key + GAP
	var grid: Vector2 = _board.get_meta("grid")
	var natural := Vector2(grid.x * _cell.x, grid.y * _cell.y)
	for id in place_keys:
		var b := place_keys[id] as Control
		b.size = key
		b.position = _spot(int(id)) - key * 0.5
	var room := LIST_RECT.size.x - 24.0     # the scroll bar takes a strip
	var f := minf(1.0, room / natural.x)
	_board.scale = Vector2(f, f)
	_board.custom_minimum_size = natural * f


func _spot(id: int) -> Vector2:
	for n in M.NODES:
		if int(n[0]) == id:
			return Vector2((float(n[2]) + 0.5) * _cell.x, (float(n[3]) + 0.5) * _cell.y)
	return Vector2.ZERO


func _draw_links(board: Control) -> void:
	for e in M.EDGES:
		var a := _spot(int(e[0]))
		var b := _spot(int(e[1]))
		if e.size() > 2:
			board.draw_dashed_line(a, b, LINE, 2.0, 8.0)
		else:
			board.draw_line(a, b, LINE, 3.0)
	if _snap.is_empty():
		return
	var half := _cell - GAP
	for id in _snap["visited"]:
		board.draw_circle(_spot(int(id)) - half * 0.5, 6.0, GOLD)


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var row := _flow(_list, "Samples")
	for id in T.SAMPLES:
		var at := id
		sample_keys[id] = _chip(row, tx(id), id == String(trial["sample"]), func(): pick_sample(at))
	for line in known_lines():
		_line_in(_list, line, 15, INK)
	_board = _make_board()
	var holder := CenterContainer.new()
	holder.name = "BoardWrap"
	holder.add_child(_board)
	_list.add_child(holder)
	_fit_board()
	_line_in(_list, type_line(), 14, DIM)
	_line_in(_list, tx("legend"), 14, DIM)
	var wr := _flow(_list, "Walk")
	walk_key = _chip(wr, tx("k_walk"), walk_mode, toggle_walk)
	on_key = _key(tx("k_on"), walk_on)
	stop_key = _key(tx("k_stop"), stop_walk)
	wr.add_child(on_key)
	wr.add_child(stop_key)
	on_key.disabled = String(_snap["can"]["on"]) != T.W_OK
	stop_key.disabled = String(_snap["can"]["stop"]) != T.W_OK
	_line_in(_list, at_line(), 15, INK)
	_line_in(_list, spot_line(), 15, INK)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	_line_in(_list, tx("g_pocket"), 17, GOLD)
	var pr := _flow(_list, "Pocket")
	arm_key = _key(tx("k_arm"), arm, true)
	disarm_key = _key(tx("k_disarm"), disarm)
	pr.add_child(arm_key)
	pr.add_child(disarm_key)
	arm_key.disabled = String(_snap["can"]["arm"]) != T.W_OK
	disarm_key.disabled = String(_snap["can"]["disarm"]) != T.W_OK
	if bool(_snap["pocket"]):
		_line_in(_list, tx("armed") % [str(T.PAY), pct(R.POCKET_CHANCE)], 15, GOLD)
	again_key = null
	pass_key = null
	if String(_snap["pending"]) == "again":
		_line_in(_list, tx("g_again"), 17, GOLD)
		_line_in(_list, tx("ask_again") % [str(T.PAY), pct(R.AGAIN_CHANCE)], 15, GOLD)
		var ar := _flow(_list, "Again")
		again_key = _key(tx("k_again"), again, true)
		pass_key = _key(tx("k_pass"), pass_again)
		ar.add_child(again_key)
		ar.add_child(pass_key)
		again_key.disabled = String(_snap["can"]["again"]) != T.W_OK
	var goal_row := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % str(T.EXTRA_MAX), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	if String(_res.get("state", T.ST_GOING)) == T.ST_GOING:
		_line_in(_right, tx("e_none") % str(T.END), 16, INK)
	else:
		var grid := UiTheme.grid(3, 12)
		grid.name = "Compare"
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(grid)
		for text in [tx("c_what"), tx("c_base"), tx("c_mine")]:
			_line_in(grid, text, 15, GOLD)
		for r in table_rows(_res):
			for i in 3:
				_line_in(grid, String(r[i]), 15, DIM if i == 0 else INK)
		for line in why_lines(_res):
			_line_in(_right, line, 15, GOLD)
		if bool(trial["goal"]):
			_line_in(_right, verdict_line(_res), 16, GOOD if bool(_res["met"]) else GOLD)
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
	_snap = T.snapshot(trial)
	_res = T.result(trial)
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
