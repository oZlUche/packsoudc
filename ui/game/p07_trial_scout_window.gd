## P07-T08 Faithless scouting window ("用有限的时间抢到先手"). Marked "practice only". Left: the sample map, the known
## conditions (both cards held, plain ambush, foe Health 200, foe first move 1.2 s, own 2.4 s), the map as a little board
## (press a place next to you to walk there), where you stand, steps, Peek paid, Marks and insight; Peek 1 / 2 / 3 shows
## the cost first and only [Pay] takes it, [No Peek] drops the quote; [Try it] opens one line of goal and can be folded.
## Right, only after [Ambush] in front of the foe: the same cards straight in beside this route (steps, Peek paid, extra
## over direct, Marks, insight, Health left, both first moves), then (goal open) met or the gap. [Hint] adds one level
## per press (road, Peek and which part is unmet; then how sides and Peek move the first move together), never picks a
## place or a payment. [Retry] starts the same conditions again, [Undo] takes back the last step or payment, [Back]
## (focus goes back to the opener). Every change clears the result and the hints. Nothing is saved.
class_name P07TrialScoutWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_scout.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const LINE := Color("b9ab92")
## One place on the little board
const CELL := Vector2(104, 64)
const KEY := Vector2(82, 46)

const TEXT := {
	"title": {"zh": "无信者侦察 · 用有限的时间抢到先手（演练）", "en": "Faithless scouting · first move on a budget (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 按固定数值推演，不是一场实战",
		"en": "Practice only, no real run · no score, reward or discovery · worked out from fixed numbers, not a real fight"},
	"g_map": {"zh": "地图", "en": "Map"},
	"two_ways": {"zh": "双入口可绕行", "en": "Two ways in"},
	"dead_end": {"zh": "单入口", "en": "One way in"},
	"second_past": {"zh": "第二邻点在它身后", "en": "Second side behind the foe"},
	"bad_entry": {"zh": "唯一入口是搜索点", "en": "Only way in is a search spot"},
	"no_way": {"zh": "没有入口", "en": "No way in"},
	"known": {"zh": "已知：你带着%s和%s，固定用普通偷袭。敌人生命 %s，首动 %s 秒；你首动 %s 秒。", "en": "Known: you hold %s and %s and use the plain ambush. Foe Health %s, first move %s s; yours %s s."},
	"rule_mark": {"zh": "%s：第一次走到它旁边的普通点各得一枚（最多 %s 枚），每枚偷袭多削 %s%%，并让它首动晚 %s 秒。", "en": "%s: the first visit to each plain place beside it gives one (at most %s); each makes the ambush take %s%% more and its first move %s s later."},
	"rule_peek": {"zh": "%s：站在它旁边、出手前付 1～3 点时间，付几点得几层洞察，每层让它首动晚 %s 秒；只能探一次。洞察最多 %s 层。", "en": "%s: beside it and before acting, pay 1 to 3 time for that many insight; each makes its first move %s s later; once only. Insight at most %s."},
	"legend": {"zh": "S 起点 · E 敌人（固定战点）· 普通点可拿暗记 · X 搜索点", "en": "S start · E the foe (fixed fight) · plain places can give Marks · X search spot"},
	"x_at": {"zh": "你在 %s · 走了 %s 步 · 探头付 %s 点 · 暗记 %s · 洞察 %s", "en": "At %s · %s steps · Peek paid %s · Marks %s · insight %s"},
	"x_marks_none": {"zh": "无", "en": "none"},
	"x_first": {"zh": "照现在：它首动 %s 秒，你 %s 秒", "en": "As it stands: its first move %s s, yours %s s"},
	"g_peek": {"zh": "探头（先报价，付了才算）", "en": "Peek (see the cost, then pay)"},
	"k_peek": {"zh": "探 %s", "en": "Peek %s"},
	"quote": {"zh": "付 %s 点 → 洞察 %s，它首动 %s 秒；比直达多耗 %s", "en": "Pay %s → insight %s, its first move %s s; %s over direct"},
	"k_pay": {"zh": "付", "en": "Pay"},
	"k_skip": {"zh": "不探", "en": "No Peek"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：比直达最多多耗 %s 点，偷袭后它剩余生命不超过 %s，并且你严格先动。时间只用来判题，不改路费。", "en": "Goal: at most %s over the direct route, the foe at most %s Health after the ambush, and you move strictly first. Time only judges; it changes no cost."},
	"k_settle": {"zh": "偷袭结算", "en": "Ambush"},
	"k_retry": {"zh": "原条件重试", "en": "Retry"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "走到敌人面前，按「偷袭结算」，这里并排列出同样的牌直达和你这条路。", "en": "Reach the foe and press Ambush: the same cards straight in and your route show here side by side."},
	"e_no_way": {"zh": "这张图走不到它：没有可比的路线，也不会给出结果。", "en": "This map never reaches it: there is no route to compare and no result."},
	"c_what": {"zh": "", "en": ""},
	"c_base": {"zh": "同牌直达", "en": "Straight in"},
	"c_mine": {"zh": "这条路", "en": "Your route"},
	"r_steps": {"zh": "步数", "en": "Steps"},
	"r_paid": {"zh": "探头支出", "en": "Peek paid"},
	"r_extra": {"zh": "比直达多耗", "en": "Over direct"},
	"r_marks": {"zh": "暗记", "en": "Marks"},
	"r_insight": {"zh": "洞察", "en": "Insight"},
	"r_left": {"zh": "偷袭后余血", "en": "Health left"},
	"r_foe": {"zh": "它首动", "en": "Its first move"},
	"r_me": {"zh": "你首动", "en": "Your first move"},
	"s_secs": {"zh": "%s 秒", "en": "%s s"},
	"same_note": {"zh": "同秒：题目里不算你先动；实战的出手顺序不因此改变。", "en": "Same second: not first for this goal; the real order is not changed by it."},
	"v_met": {"zh": "达成：多耗 %s ≤ %s，余血 %s ≤ %s，你 %s 秒先于它 %s 秒。", "en": "Met: %s over ≤ %s, %s Health left ≤ %s, you at %s s before it at %s s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"v_budget": {"zh": "多耗 %s，超出 %s", "en": "%s over, past %s"},
	"v_left": {"zh": "余血 %s，高于 %s", "en": "%s Health left, above %s"},
	"v_same": {"zh": "双方都在 %s 秒，同秒不算先动", "en": "both at %s s; same second is not first"},
	"v_late": {"zh": "它 %s 秒就动，比你的 %s 秒早", "en": "it moves at %s s, before your %s s"},
	"r_settled": {"zh": "这一次已经结算；撤销或原条件重试后再走", "en": "Already settled; undo or retry to go on"},
	"r_not_at": {"zh": "要站在敌人面前才能偷袭结算", "en": "Stand in front of the foe to ambush"},
	"r_nothing": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_quote": {"zh": "先选探几点", "en": "Pick how much to peek first"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_settle_first": {"zh": "先走到它面前结算一次，才有可对照的结果。", "en": "Reach it and settle once first; then there is something to compare."},
	"h_no_way": {"zh": "这张图没有能走到它的路，换一张图。", "en": "No way reaches it on this map; try another map."},
	"h_road": {"zh": "路费：比直达多走 %s 步。", "en": "Road: %s steps more than straight in."},
	"h_paid": {"zh": "探头：付了 %s 点。", "en": "Peek: paid %s."},
	"h_gap_budget": {"zh": "没满足：多耗 %s，上限 %s。", "en": "Unmet: %s over, the limit is %s."},
	"h_gap_left": {"zh": "没满足：余血 %s，要不超过 %s。", "en": "Unmet: %s Health left, needs %s or less."},
	"h_gap_same": {"zh": "没满足：它和你都是 %s 秒，要比你晚。", "en": "Unmet: both at %s s; it has to be later than you."},
	"h_gap_late": {"zh": "没满足：它 %s 秒，比你的 %s 秒早。", "en": "Unmet: it at %s s, earlier than your %s s."},
	"h_met": {"zh": "三项都满足了。", "en": "All three are met."},
	"h_sides": {"zh": "从不同来向到它旁边，每个来向一枚暗记（这张图接敌前最多 %s 枚），每层让它晚 %s 秒，暗记还让偷袭多削 %s%%。", "en": "Reaching it from different sides gives a Mark per side (at most %s on this map before contact); each layer makes it %s s later, and a Mark takes %s%% more."},
	"h_together": {"zh": "暗记和探头一起算洞察（最多 %s 层）：绕路要花步数，探头要花点数，两者合起来决定它晚多少。", "en": "Marks and Peek add up as insight (at most %s): detours cost steps, Peek costs points, and together they decide how late it moves."},
}

var trial: Dictionary = {}
var message := ""
var place_keys: Dictionary = {}
var sample_keys: Dictionary = {}
var peek_keys: Dictionary = {}
var pay_key: Button = null
var skip_key: Button = null
var try_key: Button = null
var settle_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _board: Control = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false
var _room := Vector2.ZERO
var _quote_label: Label = null
var _msg_label: Label = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample: String = "two_ways", room := Vector2.ZERO) -> P07TrialScoutWindow:
	if host == null:
		return null
	var w := P07TrialScoutWindow.new()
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
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 18, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	settle_key = UiTheme.make_stone_button(tx("k_settle"), settle, true)
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [settle_key, retry_key, undo_key, hint_key, back_key]:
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
		# a capped room: scale the panel itself (the window's own content scale was seen not to shrink an embedded
		# window's drawing, which then got cut off)
		content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		stone.set_anchors_preset(Control.PRESET_TOP_LEFT)
		stone.size = Vector2(DESIGN)
		stone.scale = Vector2(f, f)
	popup_centered(Vector2i(Vector2(DESIGN) * f))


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
## (read after the rebuild): "place:<id>", "peek:<n>", "pay", "skip", "sample:<id>", "try"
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
			return place_keys.get(parts[1], null)
		"peek":
			return peek_keys.get(int(parts[1]), null)
		"pay":
			if _quote_label != null:
				return _quote_label
			return pay_key
		"skip":
			return peek_keys.get(1, null)
		"sample":
			return sample_keys.get(parts[1], null)
		"try":
			return try_key
	return null


func walk(to: String) -> bool:
	return _apply(T.walk(trial, to), "place:" + to)


func quote(n: int) -> bool:
	return _apply(T.quote(trial, n), "pay")


func pay() -> bool:
	return _apply(T.confirm(trial), "pay")


func skip() -> bool:
	return _apply(T.skip(trial), "skip")


func settle() -> bool:
	var ok := _apply(T.settle(trial))
	_to_hint = ok
	return ok


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial))


func pick_sample(id: String) -> bool:
	if id == String(trial["sample"]):
		return false
	return _apply(T.change_sample(trial, id), "sample:" + id)


func toggle_goal() -> void:
	_apply(T.set_goal(trial, not bool(trial["goal"])), "try")


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_hint = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	var v := T.verdict(trial)
	return v != T.MET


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
static func secs(tenths: int) -> String:
	return "%.1f" % (float(tenths) / 10.0)


static func card(id: String) -> String:
	return "【%s】" % C.name_of(id, lang()) if lang() == "zh" else C.name_of(id, lang())


static func reason(why: String) -> String:
	if why == T.X_SETTLED:
		return tx("r_settled")
	if why == T.X_NOT_AT:
		return tx("r_not_at")
	if why == T.X_NOTHING:
		return tx("r_nothing")
	if why == T.X_QUOTE:
		return tx("r_quote")
	return SC.text(why, lang())


func rec() -> Dictionary:
	return trial["rec"]


func known_lines() -> Array[String]:
	var out: Array[String] = []
	out.append(tx("known") % [card("01P4"), card("01S3"), str(T.FOE_HP), secs(T.FOE0), secs(T.ME0)])
	out.append(tx("rule_mark") % [card("01P4"), str(C.MARK_MAX), str(C.MARK_PCT), secs(C.INSIGHT_STEP)])
	out.append(tx("rule_peek") % [card("01S3"), secs(C.INSIGHT_STEP), str(C.INSIGHT_MAX)])
	return out


func at_line() -> String:
	var r := rec()
	var marks: Array = r["marks"]
	var names := tx("x_marks_none") if marks.is_empty() else ("、" if lang() == "zh" else ", ").join(PackedStringArray(marks))
	return tx("x_at") % [String(r["at"]), str(int(r["steps"])), str(int(r["paid"])), names, str(SC.insight(r))]


func first_line() -> String:
	var r := rec()
	var fs := C.first_strikes(T.FOE0, T.ME0, (r["marks"] as Array).size(), int(r["probe"]), false)
	return tx("x_first") % [secs(int(fs["foe"])), secs(int(fs["me"]))]


func quote_line() -> String:
	var n := int(trial["quote"])
	if n <= 0:
		return ""
	var q := T.quote(trial, n)
	if not bool(q["ok"]):
		return ""
	var res: Dictionary = q["res"]
	return tx("quote") % [str(n), str(int(res["insight"])), secs(int(res["foe"])), str(int(res["extra"]))]


## Rows of the side-by-side table: [label, straight in, your route]
func table_rows(r: Dictionary) -> Array:
	var b: Dictionary = r["base"]
	var m: Dictionary = r["mine"]
	return [
		[tx("r_steps"), str(int(b["steps"])), str(int(m["steps"]))],
		[tx("r_paid"), str(int(b["paid"])), str(int(m["paid"]))],
		[tx("r_extra"), str(int(b["extra"])), str(int(m["extra"]))],
		[tx("r_marks"), str(int(b["marks"])), str(int(m["marks"]))],
		[tx("r_insight"), str(int(b["insight"])), str(int(m["insight"]))],
		[tx("r_left"), str(int(b["left"])), str(int(m["left"]))],
		[tx("r_foe"), tx("s_secs") % secs(int(b["foe"])), tx("s_secs") % secs(int(m["foe"]))],
		[tx("r_me"), tx("s_secs") % secs(int(b["me"])), tx("s_secs") % secs(int(m["me"]))],
	]


func verdict_line(r: Dictionary) -> String:
	var m: Dictionary = r["mine"]
	if bool(r["met"]):
		return tx("v_met") % [str(int(m["extra"])), str(T.BUDGET), str(int(m["left"])), str(T.LEFT_MAX), secs(int(m["me"])), secs(int(m["foe"]))]
	var parts: PackedStringArray = []
	for g in r["gaps"]:
		var gap := g as Dictionary
		match String(gap["key"]):
			T.G_BUDGET:
				parts.append(tx("v_budget") % [str(int(gap["have"])), str(int(gap["need"]))])
			T.G_LEFT:
				parts.append(tx("v_left") % [str(int(gap["have"])), str(int(gap["need"]))])
			T.G_SAME:
				parts.append(tx("v_same") % secs(int(gap["have"])))
			T.G_LATE:
				parts.append(tx("v_late") % [secs(int(gap["have"])), secs(int(gap["need"]))])
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial, int(trial["hint"])):
		var h := raw as Dictionary
		var key := String(h["key"])
		match key:
			"h_road", "h_paid":
				out.append(tx(key) % str(int(h["n"])))
			"h_gap_budget", "h_gap_left":
				out.append(tx(key) % [str(int(h["have"])), str(int(h["need"]))])
			"h_gap_same":
				out.append(tx(key) % secs(int(h["have"])))
			"h_gap_late":
				out.append(tx(key) % [secs(int(h["have"])), secs(int(h["need"]))])
			"h_sides":
				out.append(tx(key) % [str(int(h["n"])), secs(int(h["step"])), str(int(h["pct"]))])
			"h_together":
				out.append(tx(key) % str(int(h["max"])))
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


## The map as a little board: every place is a key (press one next to you to walk), links are drawn between them
func _make_board() -> Control:
	var spots: Dictionary = T.SPOTS.get(String(trial["sample"]), {})
	var cols := 1
	var rows := 1
	for p in spots.values():
		cols = maxi(cols, int(p[0]) + 1)
		rows = maxi(rows, int(p[1]) + 1)
	var board := Control.new()
	board.name = "Board"
	board.custom_minimum_size = Vector2(cols * CELL.x, rows * CELL.y)
	board.draw.connect(_draw_links.bind(board))
	place_keys.clear()
	var r := rec()
	var m := T.map_of(trial)
	for n in spots:
		var to := String(n)
		var kind := String((m["nodes"] as Dictionary).get(to, ""))
		var b := UiTheme.make_stone_button(to, func(): walk(to), kind == SC.N_BATTLE)
		b.toggle_mode = true
		b.set_pressed_no_signal(to == String(r["at"]))
		b.custom_minimum_size = KEY
		b.size = KEY
		b.position = _spot(spots, to) - KEY * 0.5
		board.add_child(b)
		place_keys[to] = b
	return board


func _spot(spots: Dictionary, n: String) -> Vector2:
	var p: Array = spots.get(n, [0, 0])
	return Vector2((float(p[0]) + 0.5) * CELL.x, (float(p[1]) + 0.5) * CELL.y)


func _draw_links(board: Control) -> void:
	var spots: Dictionary = T.SPOTS.get(String(trial.get("sample", "")), {})
	var m := T.map_of(trial) if not trial.is_empty() else {}
	for l in m.get("links", []):
		board.draw_line(_spot(spots, String(l[0])), _spot(spots, String(l[1])), LINE, 3.0)
	var r: Dictionary = trial.get("rec", {})
	for n in r.get("marks", []):
		board.draw_circle(_spot(spots, String(n)) + Vector2(KEY.x * 0.5, -KEY.y * 0.5), 7.0, GOLD)


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	peek_keys.clear()
	_line_in(_list, tx("g_map"), 17, GOLD)
	var row := _flow(_list, "Maps")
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
	_line_in(_list, tx("legend"), 14, DIM)
	_line_in(_list, at_line(), 15, INK)
	_line_in(_list, first_line(), 15, INK)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	_line_in(_list, tx("g_peek"), 17, GOLD)
	var pr := _flow(_list, "Peek")
	for n in range(1, C.PROBE_MAX + 1):
		var at := n
		var chip := _chip(pr, tx("k_peek") % str(n), n == int(trial["quote"]), func(): quote(at))
		chip.custom_minimum_size.x = 96.0     # a short label was seen cut by one glyph in a tight row
		peek_keys[n] = chip
	var q := quote_line()
	pay_key = UiTheme.make_stone_button(tx("k_pay"), pay, true)
	skip_key = UiTheme.make_stone_button(tx("k_skip"), skip)
	pr.add_child(pay_key)
	pr.add_child(skip_key)
	pay_key.disabled = q == ""
	skip_key.disabled = q == ""
	_quote_label = _line_in(_list, q, 15, GOLD) if q != "" else null
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % [str(T.BUDGET), str(T.LEFT_MAX)], 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var v := T.verdict(trial)
	if v == T.NO_ROUTE:
		_line_in(_right, tx("e_no_way"), 16, GOLD)
	elif v == T.NONE:
		_line_in(_right, tx("e_none"), 16, INK)
	else:
		var r: Dictionary = trial["settled"]
		var grid := UiTheme.grid(3, 12)
		grid.name = "Compare"
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(grid)
		for text in [tx("c_what"), tx("c_base"), tx("c_mine")]:
			_line_in(grid, text, 15, GOLD)
		for row in table_rows(r):
			for i in 3:
				_line_in(grid, String(row[i]), 15, DIM if i == 0 else INK)
		if bool((r["mine"] as Dictionary)["same"]):
			_line_in(_right, tx("same_note"), 15, DIM)
		if bool(trial["goal"]):
			_line_in(_right, verdict_line(r), 16, GOOD if bool(r["met"]) else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	var r := rec()
	settle_key.disabled = String(r["at"]) != String(r["enemy"]) or not (trial["settled"] as Dictionary).is_empty()
	undo_key.disabled = (trial["undo"] as Array).is_empty()
	retry_key.disabled = (trial["undo"] as Array).is_empty() and (trial["settled"] as Dictionary).is_empty()
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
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
