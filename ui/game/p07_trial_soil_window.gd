## P07-T38 gardener window ("给白菜借地，还能留下黑豆吗"). Marked "practice only". Left: the plan (06S3 held or not),
## what is known (chapter, where, gold, cards), the trade keys at m1 (a black bean, a cabbage, a cabbage with iron ore),
## searching n2 by hand, walking away, the chapter's end; the pieces (each with its source, whether it counts and why,
## the soil's target and the open deal marked), the chosen piece's preview (soil_look: nothing changes; the target that
## stops being the soil's and the kinds that stop counting are separate lines), then the keys: lend the soil / keep the
## deal as it is / put down / pick up / sell / clear the choice / the same soil again; [Try it] opens the goal. No piece
## is ever chosen for the player. Right: the original (the same premise, the soil kept on the black bean), what was
## done, the read back (gold, deals, the soil's target uid / held / source / this chapter), the verdict with the goal
## open; [Hint] adds one level. [When does a deal end] shows the A2 refusals and read backs. [Retry], [Undo], [Back].
class_name P07TrialSoilWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_soil.gd")
const D := preload("res://core/run/faith/p07_trial_soil_deal.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_gardener_seed_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "花匠 · 给白菜借地，还能留下黑豆吗（演练）", "en": "Gardener · soil for the cabbage, and the black bean too? (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 只在背包与交易时操作", "en": "Practice only · no score or reward · only in the bag and at a deal"},
	"g_plan": {"zh": "方案（换方案 = 重开）", "en": "Plan (a switch starts again)"},
	"pl_card": {"zh": "持 %s", "en": "Hold %s"},
	"pl_none": {"zh": "不持牌", "en": "No card"},
	"known": {"zh": "已知：第 %s 章，在 %s，%s 金（开局 %s）。持有 %s。每计入一种 3 点下战盾，同种只计一次。", "en": "Known: chapter %s, at %s, gold %s (start %s). Holding %s. 3 shield next fight for each kind counted, one kind once."},
	"start": {"zh": "起点", "en": "the start"},
	"g_trade": {"zh": "交易与路线（m1 每件 2 金）", "en": "Deals and route (m1: 2 gold each)"},
	"k_buy_bean": {"zh": "在 m1 买黑豆", "en": "Buy a black bean at m1"},
	"k_buy_cab": {"zh": "在 m1 买白菜", "en": "Buy a cabbage at m1"},
	"k_buy_ore": {"zh": "在 m1 买白菜和铁矿", "en": "Buy a cabbage and iron ore at m1"},
	"k_wild": {"zh": "去 n2 亲采", "en": "Search n2 by hand"},
	"k_walk": {"zh": "先走去 n1", "en": "Walk to n1"},
	"k_end": {"zh": "结束本章", "en": "End the chapter"},
	"g_pieces": {"zh": "背包（点选一件）", "en": "Bag (pick one)"},
	"piece": {"zh": "%s（%s）", "en": "%s (%s)"},
	"p_counts": {"zh": "%s · 计入：%s", "en": "%s · counts: %s"},
	"p_not": {"zh": "%s · 不计入：%s", "en": "%s · does not count: %s"},
	"p_gone": {"zh": "%s · %s", "en": "%s · %s"},
	"p_target": {"zh": " · 借地目标", "en": " · the soil's target"},
	"p_deal": {"zh": " · 本笔", "en": " · this deal"},
	"status": {"zh": "现在计入 %s：%s 盾", "en": "Counted now: %s → shield %s"},
	"deal_open": {"zh": "本笔交易还开着：%s（借地%s）", "en": "This deal is still open: %s (soil %s)"},
	"deal_free": {"zh": "未用", "en": "not used"},
	"deal_used": {"zh": "已用", "en": "used"},
	"deal_none": {"zh": "现在没有打开的交易", "en": "No deal is open now"},
	"pv_lapse": {"zh": "预览（不扣）：借地目标从 %s 换走，它不再靠借地计入", "en": "Preview (nothing spent): the soil leaves %s; it no longer counts by the soil"},
	"pv_lapse_none": {"zh": "预览（不扣）：没有旧的借地目标失效", "en": "Preview (nothing spent): no old soil target lapses"},
	"pv_lose": {"zh": "退出计数的种类：%s", "en": "Kinds that stop counting: %s"},
	"pv_gain": {"zh": "新计入的种类：%s", "en": "Kinds that start counting: %s"},
	"pv_shield": {"zh": "盾 %s → %s", "en": "Shield %s → %s"},
	"pv_why": {"zh": "不能借地：%s", "en": "No soil: %s"},
	"k_soil": {"zh": "借地给这件", "en": "Lend it the soil"},
	"k_keep": {"zh": "保留原借地", "en": "Keep the soil as it is"},
	"k_drop": {"zh": "放下", "en": "Put down"},
	"k_pick": {"zh": "拾起", "en": "Pick up"},
	"k_sell": {"zh": "卖掉", "en": "Sell"},
	"k_cancel": {"zh": "取消选择", "en": "Clear choice"},
	"k_resend": {"zh": "同一次借地再发", "en": "Same soil again"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"k_deal": {"zh": "这笔何时结束", "en": "When does a deal end"},
	"k_deal_off": {"zh": "收起对照", "en": "Hide comparison"},
	"goal": {"zh": "目标：两笔买卖后，黑豆和白菜都计入，保住 6 点下战盾。", "en": "Goal: after two deals, both the black bean and the cabbage count: 6 shield next fight."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（同前提%s，借地留在黑豆）：计入 %s，%s 盾", "en": "Original (same premise%s, the soil kept on the black bean): %s, shield %s"},
	"r_orig_wild": {"zh": "、已亲采", "en": ", n2 by hand"},
	"r_orig_tame": {"zh": "、没亲采", "en": ", no n2"},
	"r_mine": {"zh": "你的动作：", "en": "What you did:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"l_buy": {"zh": "买 %s，花 %s，余 %s", "en": "Bought %s for %s, %s left"},
	"l_soil": {"zh": "借地给 %s%s · 盾 %s → %s", "en": "Soil on %s%s · shield %s → %s"},
	"l_lapse_on": {"zh": "（%s 失效）", "en": " (%s lapses)"},
	"l_search": {"zh": "亲采 %s · 盾 %s → %s", "en": "Searched %s · shield %s → %s"},
	"l_go": {"zh": "走到 %s", "en": "Walked to %s"},
	"l_keep": {"zh": "保留原借地，这笔结束", "en": "Kept the soil; the deal ends"},
	"l_drop": {"zh": "放下 %s · 盾 %s → %s", "en": "Put down %s · shield %s → %s"},
	"l_pick": {"zh": "拾起 %s · 盾 %s → %s", "en": "Picked up %s · shield %s → %s"},
	"l_sell": {"zh": "卖掉 %s，得 1 金 · 盾 %s → %s", "en": "Sold %s for 1 · shield %s → %s"},
	"l_end": {"zh": "结束本章 → 第 %s 章 · 盾 %s → %s", "en": "Chapter ended → chapter %s · shield %s → %s"},
	"r_gold": {"zh": "读回：花了 %s 金，余 %s；成交 %s 笔", "en": "Read back: spent %s, %s left; deals %s"},
	"r_target": {"zh": "借地目标：%s（编号 %s）· %s · %s · %s", "en": "Soil target: %s (no. %s) · %s · %s · %s"},
	"r_target_none": {"zh": "借地目标：无", "en": "Soil target: none"},
	"t_held": {"zh": "在手", "en": "held"},
	"t_away": {"zh": "不在手", "en": "not held"},
	"t_live": {"zh": "本章有效", "en": "this chapter"},
	"t_old": {"zh": "已过章", "en": "an earlier chapter"},
	"t_counts": {"zh": "靠借地计入", "en": "counts by the soil"},
	"t_not": {"zh": "不靠借地计入", "en": "not counted by the soil"},
	"v_met": {"zh": "达成：两笔都在 m1 成交，黑豆和白菜都计入，%s 盾。", "en": "Met: both deals at m1, the black bean and the cabbage both count, shield %s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_deals": {"zh": "还没先买黑豆、再买白菜", "en": "not a black bean, then a cabbage, bought yet"},
	"g_bean": {"zh": "黑豆没计入", "en": "the black bean does not count"},
	"g_cabbage": {"zh": "白菜没计入", "en": "the cabbage does not count"},
	"g_shield": {"zh": "差 %s 盾", "en": "%s shield short"},
	"r_replay": {"zh": "同一次借地：回到第一次结果，没有再改", "en": "The same soil: the first result, nothing changed again"},
	"r_old_confirm": {"zh": "旧的借地（重开、换方案或退一步之前的），不认", "en": "An old soil (before a retry, a switch or a step back); refused"},
	"r_no_confirm": {"zh": "还没有借过地", "en": "No soil lent yet"},
	"r_no_deal": {"zh": "现在没有打开的交易", "en": "No deal is open"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_deals": {"zh": "缺交易：两笔都要在 m1 成交，先黑豆、后白菜。", "en": "Deals missing: both at m1, a black bean first, then a cabbage."},
	"h_bean": {"zh": "缺黑豆：现在没有一份黑豆计入。", "en": "The black bean: no black bean counts now."},
	"h_cabbage": {"zh": "缺白菜：现在没有一份白菜计入。", "en": "The cabbage: no cabbage counts now."},
	"h_shield": {"zh": "差 %s 盾。", "en": "%s shield short."},
	"h_src_soil": {"zh": "来源一：借地只给本章当笔刚买的一份可种物；换给新的一份，旧的一份就不再靠借地计入，但它仍在背包里。", "en": "Source one: the soil goes only to a plant bought in this chapter's open deal; moved to a new one, the old one no longer counts by it, but stays in the bag."},
	"h_src_wild": {"zh": "来源二：本章在自然点亲手采到的可种物自己就计入。", "en": "Source two: a plant found by hand at a natural point this chapter counts by itself."},
	"h_src_one": {"zh": "同一种只计一次：两个来源落在同一种上，不会多给盾。", "en": "One kind counts once: two sources on one kind give no more shield."},
	"a_title": {"zh": "这笔成交何时结束（每行只改一处）", "en": "When does a deal end (one change a row)"},
	"a_refuse": {"zh": "%s：不生效（%s）· 金 %s → %s · 目标 %s → %s · 盾 %s → %s", "en": "%s: refused (%s) · gold %s → %s · target %s → %s · shield %s → %s"},
	"a_ore": {"zh": "同笔的铁矿", "en": "the iron ore of the same deal"},
	"a_own": {"zh": "自带的同名黑豆", "en": "the black bean brought along"},
	"a_last": {"zh": "上一笔的黑豆", "en": "the black bean of the deal before"},
	"a_no_card": {"zh": "不持牌", "en": "no card held"},
	"a_again": {"zh": "本笔用过后再借", "en": "again after the soil was used on this deal"},
	"a_walked": {"zh": "成交后先走再借", "en": "walked away first, then the soil"},
	"a_tl": {"zh": "%s：%s · 金 %s · 目标 %s · 计入 %s · %s 盾", "en": "%s: %s · gold %s · target %s · counted %s · shield %s"},
	"a_tl_wild": {"zh": "已亲采", "en": "n2 by hand"},
	"a_tl_tame": {"zh": "没亲采", "en": "no n2"},
	"s_undecided": {"zh": "成交未决定", "en": "deal not decided"},
	"s_preview": {"zh": "预览白菜", "en": "cabbage previewed"},
	"s_cancel": {"zh": "预览取消", "en": "preview cancelled"},
	"s_moved": {"zh": "改借后", "en": "soil moved"},
	"s_drop": {"zh": "放下白菜", "en": "cabbage put down"},
	"s_pick": {"zh": "重拾", "en": "picked up"},
	"s_resend": {"zh": "同一回调再到", "en": "the same callback again"},
	"s_end": {"zh": "章末", "en": "chapter's end"},
	"s_undo": {"zh": "撤销换章", "en": "chapter end undone"},
	"s_stale": {"zh": "撤销后旧回调", "en": "an old callback after the undo"},
	"s_sell": {"zh": "卖掉白菜", "en": "cabbage sold"},
	"s_retry": {"zh": "重开", "en": "retry"},
	"s_ok": {"zh": "照做", "en": "done"},
}

var trial: Dictionary = {}
var message := ""
var deal_open := false
var plan_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var trade_keys: Dictionary = {}
var soil_key: Button = null
var keep_key: Button = null
var drop_key: Button = null
var pick_key: Button = null
var sell_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var try_key: Button = null
var deal_key: Button = null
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
var _to_end := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _focus_name := ""
static var _a2: Dictionary = {}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func sep() -> String:
	return "、" if lang() == "zh" else ", "


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, plan := T.PL_CARD, room := Vector2.ZERO) -> P07TrialSoilWindow:
	if host == null:
		return null
	var w := P07TrialSoilWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(plan)
	return w


func start(plan: String) -> void:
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
	trial = T.fresh(plan)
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
## keyboard after the rebuild ("plan:<p>", "piece:<uid>", "trade:<k>", "soil", "keep", "drop", "pick", "sell",
## "cancel", "resend", "try", "deal")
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
		"plan":
			found = plan_keys.get(parts[1], null)
		"piece":
			found = piece_keys.get(int(parts[1]), null)
		"trade":
			found = _usable(trade_keys.get(parts[1], null))
		"soil":
			found = _usable(soil_key)
		"keep":
			found = _usable(keep_key)
		"drop":
			found = _usable(drop_key)
		"pick":
			found = _usable(pick_key)
		"sell":
			found = _usable(sell_key)
		"cancel":
			found = _usable(cancel_key)
		"resend":
			found = _usable(resend_key)
		"try":
			found = try_key
		"deal":
			found = deal_key
	if found == null and parts[0] != "":
		found = try_key
	return found


func set_plan(key: String) -> bool:
	if key == String(trial["plan"]):
		return false
	return _apply(T.switch_plan(trial, key), "plan:" + key)


func choose(uid: int) -> bool:
	return _apply(T.select(trial, uid), "piece:%d" % uid)


func buy(ids: Array, tag := "bean") -> bool:
	return _apply(T.buy(trial, ids), "trade:" + tag)


func wild() -> bool:
	return _apply(T.search(trial, T.WILD), "trade:wild")


func walk() -> bool:
	return _apply(T.go(trial, "n1"), "trade:walk")


func end_chapter() -> bool:
	return _apply(T.end_chapter(trial), "trade:end")


func lend() -> bool:
	return _apply(T.soil(trial), "resend")


func keep() -> bool:
	return _apply(T.keep(trial), "try")


func put_down() -> bool:
	var uid := int(trial["sel"])
	return _apply(T.drop(trial), "piece:%d" % uid)


func pick_up() -> bool:
	var uid := int(trial["sel"])
	return _apply(T.pick(trial), "piece:%d" % uid)


func sell() -> bool:
	return _apply(T.sell(trial), "try")


func cancel() -> bool:
	return _apply(T.cancel(trial), "try")


func resend(cid := "") -> bool:
	return _apply(T.resend(trial, cid), "resend")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "try")


func toggle_goal() -> void:
	_apply(T.show_goal(trial, not bool(trial["goal"])), "try")


func toggle_deal() -> void:
	if _closed:
		return
	deal_open = not deal_open
	_focus_name = "deal"
	_refresh()
	_to_end = deal_open


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_end = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return String(_res.get("state", "")) != T.ST_MET


## The id of the last soil of this copy ("" = none)
func last_soil() -> String:
	for i in range((trial["acts"] as Array).size() - 1, -1, -1):
		var a: Array = trial["acts"][i]
		if String(a[0]) == "soil":
			return String(a[2])
	return ""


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


static func item(id: String) -> String:
	return W.item_name(id)


static func names(ids: Array) -> String:
	if ids.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for id in ids:
		parts.append(item(String(id)))
	return sep().join(parts)


static func plan_name(key: String) -> String:
	return tx("pl_none") if key == T.PL_NONE else tx("pl_card") % W.card_name(T.S3)


static func cards_text(held: Array) -> String:
	if held.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for c in held:
		parts.append(W.card_name(String(c)))
	return sep().join(parts)


static func piece_name(p: Dictionary) -> String:
	return tx("piece") % [item(String(p["id"])), W.src_name(String(p["src"]))]


static func gone_text(p: Dictionary) -> String:
	var g := String(p["gone"])
	if not W.GONE_TEXT.has(g):
		return g
	var s := UiText.pick(W.GONE_TEXT[g], g)
	return s % String(p["ground"]) if g == "dropped" else s


static func piece_line(p: Dictionary) -> String:
	var nm := piece_name(p)
	var line := ""
	if not bool(p["held"]):
		line = tx("p_gone") % [nm, gone_text(p)]
	elif bool(p["counts"]):
		line = tx("p_counts") % [nm, W.reason_text(String(p["why"]))]
	else:
		line = tx("p_not") % [nm, W.reason_text(String(p["why"]))]
	if bool(p.get("target", false)):
		line += tx("p_target")
	if bool(p.get("deal", false)):
		line += tx("p_deal")
	return line


func result() -> Dictionary:
	return _res


func _piece(uid: int) -> Dictionary:
	for p in _res["pieces"]:
		if int((p as Dictionary)["uid"]) == uid:
			return p
	return {}


func _uid_name(uid: int) -> String:
	var p := _piece(uid)
	return piece_name(p) if not p.is_empty() else str(uid)


func row_line(row: Dictionary) -> String:
	var f := str(int(row["from"]))
	var to := str(int(row["to"]))
	match String(row["kind"]):
		"buy":
			return tx("l_buy") % [names(row["ids"]), str(int(row["cost"])), str(int(row["gold"]))]
		"soil":
			var lapse := int(row["lapse"])
			var lp := tx("l_lapse_on") % _uid_name(lapse) if lapse > 0 else ""
			return tx("l_soil") % [_uid_name(int(row["uid"])), lp, f, to]
		"search":
			return tx("l_search") % [String(row["at"]), f, to]
		"go":
			return tx("l_go") % String(row["at"])
		"keep":
			return tx("l_keep")
		"drop", "pick", "sell":
			return tx("l_" + String(row["kind"])) % [_uid_name(int(row["uid"])), f, to]
		"end":
			return tx("l_end") % [str(int(row["ch"])), f, to]
	return String(row["kind"])


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % str(int(_res["shield"]))
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		if String(g) == T.G_SHIELD:
			parts.append(tx("g_shield") % str(int(_res["short"])))
		else:
			parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		out.append(tx(key) % str(int(raw[1])) if key == "h_shield" else tx(key))
	return out


func target_line() -> String:
	var tg: Dictionary = _res["target"]
	if tg.is_empty():
		return tx("r_target_none")
	return tx("r_target") % [item(String(tg["id"])), str(int(tg["uid"])), tx("t_held") if bool(tg["held"]) else tx("t_away"),
		tx("t_live") if bool(tg["live"]) else tx("t_old"), tx("t_counts") if bool(tg["counts"]) else tx("t_not")]


## The A2 comparison, computed once (the same every time)
static func a2() -> Dictionary:
	if _a2.is_empty():
		_a2 = {"refusals": D.refusals(), "tame": D.timeline(false), "wild": D.timeline(true)}
	return _a2


static func tid(uid: int) -> String:
	return tx("none") if uid <= 0 else str(uid)


func deal_lines() -> Array[String]:
	var a := a2()
	var out: Array[String] = [tx("a_title")]
	for r in a["refusals"]:
		var d: Dictionary = r
		out.append(tx("a_refuse") % [tx("a_" + String(d["key"])), reason(String(d["why"])), str(int(d["gold"][0])),
			str(int(d["gold"][1])), tid(int(d["target"][0])), tid(int(d["target"][1])), str(int(d["shield"][0])),
			str(int(d["shield"][1]))])
	for k in ["tame", "wild"]:
		for r in a[k]:
			var d: Dictionary = r
			var why := String(d["why"])
			out.append(tx("a_tl") % [tx("a_tl_" + k) + " · " + tx("s_" + String(d["step"])), reason(why) if why != "" else tx("s_ok"),
				str(int(d["gold"])), (item(String(d["id"])) + " " + str(int(d["uid"]))) if int(d["uid"]) > 0 else tx("none"),
				names(d["ids"]), str(int(d["shield"]))])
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


func _refresh_list() -> void:
	_clear(_list)
	plan_keys.clear()
	piece_keys.clear()
	trade_keys.clear()
	var sel := int(trial["sel"])
	_line_in(_list, tx("g_plan"), 17, GOLD)
	var pr := _flow(_list, "Plans")
	for k in T.PLANS:
		var at := k
		plan_keys[at] = _chip(pr, plan_name(at), at == String(trial["plan"]), func(): set_plan(at))
	var here := String(_res["here"])
	_line_in(_list, tx("known") % [str(int(_res["chapter"])), tx("start") if here == "start" else here, str(int(_res["gold"])),
		str(int(_res["gold"]) + int(_res["spent"])), cards_text(_res["held"])], 15, INK)
	_line_in(_list, tx("g_trade"), 17, GOLD)
	var trade := _flow(_list, "Trade")
	trade_keys["bean"] = _key(trade, tx("k_buy_bean"), func(): buy([T.BEAN], "bean"))
	trade_keys["cab"] = _key(trade, tx("k_buy_cab"), func(): buy([T.CABBAGE], "cab"))
	trade_keys["ore"] = _key(trade, tx("k_buy_ore"), func(): buy([T.CABBAGE, T.ORE], "ore"))
	trade_keys["wild"] = _key(trade, tx("k_wild"), wild)
	trade_keys["walk"] = _key(trade, tx("k_walk"), walk)
	trade_keys["end"] = _key(trade, tx("k_end"), end_chapter)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	var fl := _flow(_list, "Pieces")
	for p in _res["pieces"]:
		var d: Dictionary = p
		var on_ground := not bool(d["held"]) and String(d["gone"]) == "dropped" and String(d["ground"]) == here
		if not bool(d["held"]) and not on_ground:
			continue
		var at := int(d["uid"])
		piece_keys[at] = _chip(fl, piece_name(d), at == sel, func(): choose(at))
	for p in _res["pieces"]:
		_line_in(_list, piece_line(p), 14, DIM)
	_line_in(_list, tx("status") % [names(_res["ids"]), str(int(_res["shield"]))], 15, INK)
	if bool(_res["deal_open"]):
		var here_now: PackedStringArray = []
		for p in _res["pieces"]:
			if bool((p as Dictionary)["deal"]):
				here_now.append(piece_name(p))
		_line_in(_list, tx("deal_open") % [sep().join(here_now), tx("deal_used") if bool(_res["deal_used"]) else tx("deal_free")], 15, INK)
	else:
		_line_in(_list, tx("deal_none"), 15, DIM)
	var pv: Dictionary = _res["preview"]
	if not pv.is_empty():
		if String(pv["why"]) != "":
			_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
		else:
			var lapse := int(pv["lapse"])
			_line_in(_list, tx("pv_lapse") % _uid_name(lapse) if lapse > 0 else tx("pv_lapse_none"), 15, INK)
			_line_in(_list, tx("pv_lose") % names(pv["lose"]), 15, INK)
			_line_in(_list, tx("pv_gain") % names(pv["gain"]), 15, INK)
			_line_in(_list, tx("pv_shield") % [str(int(pv["from"])), str(int(pv["to"]))], 15, INK)
	var chosen := _piece(sel)
	var held := not chosen.is_empty() and bool(chosen["held"])
	var ar := _flow(_list, "Acts")
	soil_key = _key(ar, tx("k_soil"), lend, not held)
	keep_key = _key(ar, tx("k_keep"), keep, not bool(_res["deal_open"]))
	drop_key = _key(ar, tx("k_drop"), put_down, not held)
	pick_key = _key(ar, tx("k_pick"), pick_up, chosen.is_empty() or held)
	sell_key = _key(ar, tx("k_sell"), sell, not held)
	cancel_key = _key(ar, tx("k_cancel"), cancel, sel <= 0)
	resend_key = _key(ar, tx("k_resend"), resend, last_soil() == "")
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tr_row, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	deal_key = _key(tr_row, tx("k_deal_off") if deal_open else tx("k_deal"), toggle_deal)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["orig"]
	_line_in(_right, tx("r_orig") % [tx("r_orig_wild") if bool(_res["wild"]) else tx("r_orig_tame"), names(o["ids"]),
		str(int(o["shield"]))], 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	_line_in(_right, tx("r_gold") % [str(int(_res["spent"])), str(int(_res["gold"])), str((_res["deals"] as Array).size())], 15, INK)
	_line_in(_right, target_line(), 15, INK)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)
	if deal_open:
		for line in deal_lines():
			_line_in(_right, line, 14, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty() and int(trial["sel"]) <= 0
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
		return
	_res = T.result(trial)
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_to_end = false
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
	if _to_end:
		var rs := _right.get_parent() as ScrollContainer
		rs.scroll_vertical = int(rs.get_v_scroll_bar().max_value)
		if _follow <= 0:
			_to_end = false
	var sc := _list.get_parent() as ScrollContainer
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
