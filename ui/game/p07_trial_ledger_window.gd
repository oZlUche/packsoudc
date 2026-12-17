## P07-T21 challenge window "steal two, slip away, keep one" on [P07TrialLedger]. Left: the starts and the contrasts,
## [Try it] and the goal, the chances, then the trip step by step: the upgrade (the offered cards with their previews,
## skip), the one rest (rest / cancel / skip), the second enemy (what it carries; steal, take, tidy; slip away paid,
## free escape, fight; drop a carried thing), after leaving (the same enemy again, a new trip). Right: a refusal on
## top, the verdict, every step with its cost, chances left and cap, the comparison from the same first fight with
## another card and the rest, the hints. Keys: [Retry], [Hint], [Back]; the pad's back (ui_cancel) closes the window.
## Nothing is saved outside the window; no real run, map, shop, loot pool or fight is touched.
class_name P07TrialLedgerWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const LW := preload("res://ui/game/p07_action_ledger_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 偷两件再溜走（演练）", "en": "Andreus · steal two, slip away (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 战斗和休息位置是构造的", "en": "Practice only, no real run · no score, reward or discovery · the fight and the rest spot are constructed"},
	"g_sample": {"zh": "题目", "en": "Starts"},
	"g_contrast": {"zh": "对照", "en": "Contrasts"},
	"s_base": {"zh": "原题", "en": "The trial"},
	"s_order": {"zh": "换顺序", "en": "Order swapped"},
	"s_miss": {"zh": "第二手失手", "en": "Second hand misses"},
	"s_empty": {"zh": "只有一件", "en": "Only one thing"},
	"s_plain": {"zh": "首战不扣次", "en": "Free first fight"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"first": {"zh": "首战：偷袭开战（扣 1），构造胜利", "en": "First fight: ambush (1 spent), a constructed win"},
	"first_plain": {"zh": "首战：直接开战（不扣），构造胜利", "en": "First fight: a plain fight (nothing spent), a constructed win"},
	"g_up": {"zh": "1. 普通升级（选一张或跳过）", "en": "1. Normal upgrade (take one or skip)"},
	"up_done": {"zh": "已选：%s", "en": "Taken: %s"},
	"up_skipped": {"zh": "已跳过", "en": "Skipped"},
	"generic": {"zh": "普通牌", "en": "Normal cards"},
	"k_skip_up": {"zh": "跳过升级", "en": "Skip"},
	"g_rest": {"zh": "2. 本趟唯一一次休息", "en": "2. This trip's one rest"},
	"k_rest": {"zh": "休息", "en": "Rest"},
	"k_rest_cancel": {"zh": "打开后取消", "en": "Open, then cancel"},
	"k_skip_rest": {"zh": "跳过休息", "en": "Skip the rest"},
	"rest_done": {"zh": "已休息：补回 %d 次", "en": "Rested: %d back"},
	"rest_skipped": {"zh": "已跳过休息", "en": "Rest skipped"},
	"g_enemy": {"zh": "3. 第二个敌人", "en": "3. The second foe"},
	"pool": {"zh": "身上还有：%s", "en": "Still carries: %s"},
	"carried": {"zh": "已到手：%s", "en": "In hand: %s"},
	"k_steal": {"zh": "偷取（第 %d 手，扣 1）", "en": "Steal (hand %d, costs 1)"},
	"k_take": {"zh": "取物", "en": "Take it"},
	"k_tidy": {"zh": "整理完，回原页", "en": "Done tidying"},
	"k_slip": {"zh": "付费溜走（扣 1）", "en": "Slip away (costs 1)"},
	"k_free": {"zh": "免费逃跑", "en": "Free escape"},
	"k_fight": {"zh": "迎战", "en": "Fight"},
	"k_drop": {"zh": "丢下%s", "en": "Drop %s"},
	"g_out": {"zh": "4. 离开之后", "en": "4. After leaving"},
	"k_again": {"zh": "再次挑战同一敌人", "en": "Challenge the same foe again"},
	"k_trip": {"zh": "新的一趟", "en": "A new trip"},
	"left_by": {"zh": "离场：%s", "en": "Left by: %s"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"g_steps": {"zh": "每一步（本次消耗 · 余量/上限）", "en": "Every step (spent · chances/cap)"},
	"step": {"zh": "%d. %s · 扣 %d · %d/%d", "en": "%d. %s · spent %d · %d/%d"},
	"g_cmp": {"zh": "对照：同一首战，其他牌并休息", "en": "Contrast: the same first fight, another card and the rest"},
	"cmp": {"zh": "%s：到第二敌前 %s · 取完两件 %s · 溜走后 %s", "en": "%s: before the foe %s · after two %s · after the slip %s"},
	"cmp_base": {"zh": "原样", "en": "As it was"},
	"cmp_mine": {"zh": "这次", "en": "This time"},
	"cmp_short": {"zh": "付不起", "en": "can't pay"},
	"cmp_none": {"zh": "未发生", "en": "did not happen"},
	"h_n": {"zh": "提示 %d/%d：", "en": "Hint %d/%d: "},
	"replay": {"zh": "这次确认已经处理过：没有再扣", "en": "This confirm was handled already: nothing charged again"},
	"t_ambush": {"zh": "偷袭开战", "en": "Ambush"},
	"t_fight": {"zh": "开战", "en": "Fight"},
	"t_won": {"zh": "胜利", "en": "Won"},
	"t_skip_up": {"zh": "跳过升级", "en": "Upgrade skipped"},
	"t_rest": {"zh": "休息", "en": "Rest"},
	"t_skip_rest": {"zh": "跳过休息", "en": "Rest skipped"},
	"t_enter": {"zh": "遇到第二个敌人", "en": "Met the second foe"},
	"t_steal": {"zh": "偷取第 %d 手", "en": "Steal, hand %d"},
	"t_steal_miss": {"zh": "偷取第 %d 手，失手被抓", "en": "Steal, hand %d: caught"},
	"t_take": {"zh": "取物 %s", "en": "Took %s"},
	"t_tidy": {"zh": "整理回页", "en": "Tidied"},
	"t_slip": {"zh": "付费溜走", "en": "Slipped away"},
	"t_free": {"zh": "免费逃跑", "en": "Free escape"},
	"t_drop": {"zh": "丢下 %s", "en": "Dropped %s"},
	"t_rechallenge": {"zh": "再次挑战", "en": "Challenged again"},
	"t_new_trip": {"zh": "新的一趟", "en": "A new trip"},
	"t_pick": {"zh": "选%s", "en": "Took %s"},
	"how_forced": {"zh": "失手被抓", "en": "caught"},
	"why_phase": {"zh": "先完成上一步", "en": "Finish the step before"},
	"why_busy": {"zh": "先取物、整理完再出手", "en": "Take and tidy first"},
	"why_left": {"zh": "随机应变不够", "en": "Not enough Wits"},
	"why_stolen": {"zh": "已经偷过，不能免费逃跑", "en": "Already stolen: no free escape"},
	"why_not_stolen": {"zh": "还没偷，不用付费溜走", "en": "Nothing stolen yet: no need to pay"},
	"why_forced": {"zh": "被抓住了，只能迎战", "en": "Caught: only a fight"},
	"why_empty": {"zh": "它身上没有能拿的了，没有扣", "en": "Nothing left to take; nothing spent"},
	"why_ended": {"zh": "这次遭遇已经结束", "en": "This encounter is over"},
	"why_write": {"zh": "没有存上，什么也没扣，可以再试", "en": "Not saved; nothing spent; try again"},
	"why_cancelled": {"zh": "取消了，没有补，也没有用掉这次休息", "en": "Cancelled: nothing back, the rest is still there"},
	"why_rest_seen": {"zh": "这次休息已经结算过，不再补", "en": "This rest is settled already: nothing more"},
	"why_stale": {"zh": "页面已经变了，按现在的再确认", "en": "The page has changed; confirm what is shown now"},
}

var state: Dictionary = {}
var goal_open := false
var refused := ""
var note := ""
var hint_level := 0
var sample_keys: Dictionary = {}
## Left keys by name: card ids, "skip_up", "rest", "rest_cancel", "skip_rest", "steal", "take", "tidy", "slip", "free",
## "fight", "drop:<item>", "again", "trip", "try"
var keys: Dictionary = {}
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
var _hint_tail: Label = null
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node, at: String = P07TrialLedger.S_BASE) -> P07TrialLedgerWindow:
	if host == null:
		return null
	var w := P07TrialLedgerWindow.new()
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
	UiTheme.label(_badge, 17, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = P07TrialLedger.fresh(at if at in P07TrialLedger.ORDER else P07TrialLedger.S_BASE)
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := first_key()
	if first != null:
		first.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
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
	return String(state["sample"])


func phase() -> String:
	return String(state["phase"])


## The first key of the step the trip is at (the upgrade's first card, the rest, the steal, ...)
func first_key() -> Button:
	for nm in ["keep", "light_step", "rest", "steal", "take", "tidy", "fight", "again", "trip"]:
		var k := keys.get(nm, null) as Button
		if k != null and not k.disabled:
			return k
	return reset_key


#region actions
## A new sample or a retry: no refusal, note or hint belongs to it
func _changed() -> void:
	refused = ""
	note = ""
	hint_level = 0
	_refresh()


## Apply an answer: a refusal is shown on top; a refused step that still changed the books (an empty pool found out,
## a failed write cleared) keeps its new state
func _take(r: Dictionary) -> bool:
	state = r["state"]
	note = tx("replay") if bool((r["res"] as Dictionary).get("replay", false)) else ""
	refused = "" if bool(r["ok"]) else why_text(String(r["why"]))
	_refresh()
	return bool(r["ok"])


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialLedger.ORDER or at == sample():
		return
	state = P07TrialLedger.switch(state, at)["state"]
	_changed()
	_anchor = sample_keys.get(at, null)


func pick(card: String) -> bool:
	return not _closed and _take(P07TrialLedger.pick(state, card))


func skip_up() -> bool:
	return not _closed and _take(P07TrialLedger.skip_up(state))


func rest(cancelled: bool = false) -> bool:
	return not _closed and _take(P07TrialLedger.rest(state, cancelled))


func skip_rest() -> bool:
	return not _closed and _take(P07TrialLedger.skip_rest(state))


func act(what: String) -> bool:
	return not _closed and _take(P07TrialLedger.confirm(state, what))


## The last request once more (what a double press or a late callback sends)
func resend() -> bool:
	return not _closed and _take(P07TrialLedger.resend(state))


func take() -> bool:
	return not _closed and _take(P07TrialLedger.take(state))


func tidy() -> bool:
	return not _closed and _take(P07TrialLedger.tidy(state))


func drop(key: String) -> bool:
	return not _closed and _take(P07TrialLedger.drop(state, key))


func again() -> bool:
	return not _closed and _take(P07TrialLedger.rechallenge(state))


func new_trip() -> bool:
	return not _closed and _take(P07TrialLedger.new_trip(state))


func reset() -> void:
	if _closed:
		return
	state = P07TrialLedger.reset(state)["state"]
	_changed()
	_anchor = reset_key


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = keys.get("try", null)


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialLedger.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialLedger.HINT_MAX:
		return false
	return not P07TrialLedger.hint(state, hint_level + 1, lang()).is_empty()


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
func why_text(why: String) -> String:
	if TEXT.has("why_" + why):
		return tx("why_" + why)
	return P07TrialLedger.text(why, lang())


static func item(key: String) -> String:
	return P07TrialLedger.item_name(key, lang())


func _items(list: Array) -> String:
	var out: PackedStringArray = []
	for k in list:
		out.append(item(String(k)))
	return ("、" if lang() == "zh" else ", ").join(out) if not out.is_empty() else "—"


func step_name(row: Dictionary) -> String:
	var tag := String(row["tag"])
	if tag.begins_with("pick:"):
		return tx("t_pick") % LW.card_name(tag.substr(5))
	match tag:
		L.A_STEAL:
			return tx("t_steal_miss" if String(row["outcome"]) == L.O_FORCED else "t_steal") % int(row["hand"])
		"take", "drop":
			return tx("t_" + tag) % item(String(row["item"]))
	return tx("t_" + tag)


func step_lines() -> Array[String]:
	var out: Array[String] = []
	var i := 0
	for row in state["steps"]:
		i += 1
		out.append(tx("step") % [i, step_name(row), int(row["cost"]), int(row["left"]), int(row["cap"])])
	return out


func verdict_line() -> String:
	var j := P07TrialLedger.judge(state)
	if not bool(j["goal"]):
		return P07TrialLedger.text("no_goal", lang())
	if not goal_open and not bool(j["met"]) or phase() in [P07TrialLedger.P_UP, P07TrialLedger.P_REST]:
		return ""
	return P07TrialLedger.gap_text(state, lang())


static func _lr(c: Vector2i) -> String:
	return "%d/%d" % [c.x, c.y]


## The comparison, once the second foe's page is left (both sides from the same first fight)
func compare_lines() -> Array[String]:
	var out: Array[String] = []
	if phase() != P07TrialLedger.P_OUT and (state.get("locked", {}) as Dictionary).is_empty():
		return out
	var base := P07TrialLedger.plan(sample(), P07TrialLedger.K_OTHER, true)
	var after := _lr(base["after"]) if String(base["how"]) == L.A_SLIP else tx("cmp_short")
	out.append(tx("g_cmp"))
	out.append(tx("cmp") % [tx("cmp_base"), _lr(base["before"]), _lr(base["after_two"]), after])
	# Only the second foe's first encounter counts (Codex T21 A2 ruling 1: a later challenge fills no gap)
	var mine_before := tx("cmp_none")
	var mine_two := tx("cmp_none")
	var first_enc := -1
	var stolen := 0
	for row in state["steps"]:
		if String(row["tag"]) == "enter" and first_enc < 0:
			first_enc = int(row["enc"])
			mine_before = "%d/%d" % [int(row["left"]), int(row["cap"])]
		elif String(row["tag"]) == "tidy" and int(row["enc"]) == first_enc:
			stolen += 1
			if stolen == 2:
				mine_two = "%d/%d" % [int(row["left"]), int(row["cap"])]
	var lock: Dictionary = state.get("locked", {})
	var mine_after := "%d/%d" % [int(lock["left"]), int(lock["cap"])] if not lock.is_empty() and int(lock["enc"]) == first_enc else tx("cmp_none")
	out.append(tx("cmp") % [tx("cmp_mine"), mine_before, mine_two, mine_after])
	return out


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for i in range(1, hint_level + 1):
		var h := P07TrialLedger.hint(state, i, lang())
		if h != "":
			out.append(tx("h_n") % [i, P07TrialLedger.HINT_MAX] + h)
	return out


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


func _key(flow: Node, nm: String, text: String, cb: Callable, off: bool = false, on: bool = false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.toggle_mode = on
	b.set_pressed_no_signal(on)
	b.disabled = off or _closed
	b.set_meta("key", nm)
	flow.add_child(b)
	keys[nm] = b
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var mains := _flow(_list, "Samples")
	var others: HFlowContainer = null
	for s in P07TrialLedger.ORDER:
		var at := String(s)
		if not at in P07TrialLedger.GOAL and others == null:
			_line_in(_list, tx("g_contrast"), 15, DIM)
			others = _flow(_list, "Contrasts")
		var b := _key(mains if at in P07TrialLedger.GOAL else others, "sample:" + at, tx("s_" + at), pick_sample.bind(at), false, at == sample())
		sample_keys[at] = b
	var goal_row := _flow(_list, "Goal")
	_key(goal_row, "try", tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	if goal_open:
		_line_in(_list, P07TrialLedger.text("goal" if P07TrialLedger.has_goal(state) else "no_goal", lang()), 16, GOLD)
	_line_in(_list, P07TrialLedger.text("practice", lang()), 14, DIM)
	_line_in(_list, L.text("chances", lang()) % [P07TrialLedger.chances(state).x, P07TrialLedger.chances(state).y], 17, INK)
	_line_in(_list, tx("first") if bool(P07TrialLedger.spec(state)["ambush"]) else tx("first_plain"), 15, INK)
	_upgrade_group()
	_rest_group()
	_enemy_group()
	_out_group()


func _upgrade_group() -> void:
	_line_in(_list, tx("g_up"), 17, GOLD)
	var rec: Dictionary = (state["led"]["ups"] as Dictionary).get(P07TrialLedger.UP, {})
	match String(rec.get("state", "")):
		C.UP_PICKED:
			_line_in(_list, tx("up_done") % LW.card_name(String(rec["pick"])), 15, INK)
			return
		C.UP_SKIPPED:
			_line_in(_list, tx("up_skipped"), 15, INK)
			return
	for card in rec.get("offer", []):
		var cf := _flow(_list, "Card_" + String(card))
		_key(cf, String(card), C.name_of(String(card), lang()), pick.bind(String(card)))
		_line_in(_list, C.preview_text(state["led"], String(card), lang()), 13, INK)
	_line_in(_list, C.text("sample", lang()), 13, DIM)
	_line_in(_list, tx("generic"), 15, INK)
	var gf := _flow(_list, "Generic")
	for g in rec.get("generic", []):
		_key(gf, String(g), LW.card_name(String(g)), pick.bind(String(g)))
	_key(_flow(_list, "SkipUp"), "skip_up", tx("k_skip_up"), skip_up)


func _rest_group() -> void:
	if phase() == P07TrialLedger.P_UP:
		return
	_line_in(_list, tx("g_rest"), 17, GOLD)
	match String(state["rest"]):
		"rest":
			var gained := 0
			for row in state["steps"]:
				if String(row["tag"]) == "rest":
					gained = int(row["gained"])
			_line_in(_list, tx("rest_done") % gained, 15, INK)
			return
		"skip":
			_line_in(_list, tx("rest_skipped"), 15, INK)
			return
	var f := _flow(_list, "Rest")
	_key(f, "rest", tx("k_rest"), rest.bind(false))
	_key(f, "rest_cancel", tx("k_rest_cancel"), rest.bind(true))
	_key(f, "skip_rest", tx("k_skip_rest"), skip_rest)


func _enemy_group() -> void:
	if not phase() in [P07TrialLedger.P_ENEMY, P07TrialLedger.P_OUT]:
		return
	_line_in(_list, tx("g_enemy"), 17, GOLD)
	_line_in(_list, tx("pool") % _items(P07TrialLedger.pool(state)), 15, INK)
	_line_in(_list, tx("carried") % _items(state["carried"]), 15, INK)
	if phase() != P07TrialLedger.P_ENEMY:
		return
	var st := L.stage(state["led"])
	var f := _flow(_list, "Hands")
	if st == L.ST_PICK:
		_key(f, "take", tx("k_take"), take)
	elif st == L.ST_TIDY:
		_key(f, "tidy", tx("k_tidy"), tidy)
	else:
		var hand := L.next_hand(state["led"])
		_key(f, "steal", tx("k_steal") % hand, act.bind(L.A_STEAL), P07TrialLedger.why_not(state, L.A_STEAL) != "")
	var out := _flow(_list, "Leave")
	for a in [L.A_SLIP, L.A_FREE, L.A_FIGHT]:
		_key(out, String(a), tx("k_" + String(a)), act.bind(String(a)), P07TrialLedger.why_not(state, String(a)) != "")
	if not (state["carried"] as Array).is_empty():
		var d := _flow(_list, "Drop")
		for it in state["carried"]:
			_key(d, "drop:" + String(it), tx("k_drop") % item(String(it)), drop.bind(String(it)))


func _out_group() -> void:
	if phase() != P07TrialLedger.P_OUT:
		return
	_line_in(_list, tx("g_out"), 17, GOLD)
	var how := String(P07TrialLedger.judge(state)["how"])
	if how != "":
		_line_in(_list, tx("left_by") % (tx("how_forced") if how == L.ST_FORCED else tx("t_" + how)), 15, INK)
	var f := _flow(_list, "After")
	var stay := L.stage(state["led"]) == L.ST_DONE and String(L.enc(state["led"])["outcome"]) == L.O_STAY
	_key(f, "again", tx("k_again"), again, not stay)
	_key(f, "trip", tx("k_trip"), new_trip)


func _refresh_right() -> void:
	_clear(_right)
	if refused != "":
		_line_in(_right, tx("n_refused") % refused, 15, GOLD)
	if note != "":
		_line_in(_right, note, 15, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(P07TrialLedger.judge(state)["met"]) else GOLD)
	_line_in(_right, tx("g_steps"), 15, DIM)
	for line in step_lines():
		_line_in(_right, line, 14, INK)
	var cmp := compare_lines()
	for k in cmp.size():
		_line_in(_right, cmp[k], 15 if k == 0 else 14, DIM if k == 0 else INK)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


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
	hint_key.disabled = not can_hint()
	var same := find_key(focus_name) if focus_name != "" else null
	if same != null and not same.disabled:
		same.grab_focus()
	elif is_instance_valid(focus) and (not focus.is_inside_tree() or (focus is Button and (focus as Button).disabled)):
		var first := first_key()
		if first != null:
			first.grab_focus()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


## A key on the left by its name (see [member keys]; samples are "sample:<id>")
func find_key(nm: String) -> Button:
	return keys.get(nm, null) as Button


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
