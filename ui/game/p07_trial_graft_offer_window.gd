## P07-T39 gardener window ("交出一份新采的作物，能保住几种"). Marked "practice only". Left: what is known (chapter,
## where, cards), the route keys (n2 by hand, on to n1, the ordinary point o1, leave the harvest unused, the chapter's
## end), the bag (each piece with its source, whether it counts and why; this harvest's finds, 06S4's target and the
## chosen pieces marked), the choice (first the piece to give up, then the target) and its preview (graft_look: nothing
## changes; the piece given, the old target that stops counting and the new target are separate lines), then the keys:
## give it up for the target / clear the choice / the same graft again; [Try it] opens the goal. Nothing is chosen for
## the player. Right: the original (the same searches, the card unused), what was done, the read back (what was given,
## 06S4's target), the A1 verdict (read before n1) with the goal open; [Hint] adds one level. [The cost of a second
## swap] shows the A2 comparison. [Retry], [Undo], [Back].
class_name P07TrialGraftOfferWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_graft_offer.gd")
const S := preload("res://core/run/faith/p07_trial_graft_offer_swap.gd")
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
	"title": {"zh": "花匠 · 交出一份新采的作物，能保住几种（演练）", "en": "Gardener · give up one fresh crop: how many kinds stay? (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 只在背包采集时选择", "en": "Practice only · no score or reward · chosen only in the bag at a harvest"},
	"known": {"zh": "已知：第 %s 章，在 %s。持有 %s。每计入一种 3 点下战盾，同种只计一次，最多四种。", "en": "Known: chapter %s, at %s. Holding %s. 3 shield next fight for each kind counted, one kind once, four at most."},
	"start": {"zh": "起点", "en": "the start"},
	"g_route": {"zh": "路线", "en": "Route"},
	"k_wild": {"zh": "去 n2 亲采", "en": "Search n2 by hand"},
	"k_next": {"zh": "去 n1 收获", "en": "Search n1"},
	"k_plain": {"zh": "去 o1 搜", "en": "Search o1"},
	"k_skip": {"zh": "不使用，离开", "en": "Leave it unused"},
	"k_end": {"zh": "结束本章", "en": "End the chapter"},
	"g_pieces": {"zh": "背包（先点交出的一件，再点要计入的一件）", "en": "Bag (first the piece to give up, then the target)"},
	"piece": {"zh": "%s（%s）", "en": "%s (%s)"},
	"p_counts": {"zh": "%s · 计入：%s", "en": "%s · counts: %s"},
	"p_not": {"zh": "%s · 不计入：%s", "en": "%s · does not count: %s"},
	"p_gone": {"zh": "%s · %s", "en": "%s · %s"},
	"p_fresh": {"zh": " · 本次收获", "en": " · this harvest"},
	"p_target": {"zh": " · 以新换旧的目标", "en": " · the swap's target"},
	"p_give": {"zh": " · 选为交出", "en": " · chosen to give up"},
	"p_aim": {"zh": " · 选为目标", "en": " · chosen as the target"},
	"status": {"zh": "现在计入 %s：%s 盾", "en": "Counted now: %s → shield %s"},
	"harvest": {"zh": "本次收获：%s（以新换旧%s）", "en": "This harvest: %s (swap %s)"},
	"h_free": {"zh": "未用", "en": "not used"},
	"h_used": {"zh": "已用", "en": "used"},
	"harvest_none": {"zh": "现在没有打开的收获", "en": "No harvest is open now"},
	"sel": {"zh": "交出：%s · 目标：%s", "en": "Give up: %s · target: %s"},
	"pv_give": {"zh": "预览（不扣）· 交出的实物：%s", "en": "Preview (nothing spent) · the piece given up: %s"},
	"pv_lapse": {"zh": "失去资格的原目标：%s", "en": "The old target that stops counting: %s"},
	"pv_aim": {"zh": "新计入目标：%s", "en": "The new target: %s"},
	"pv_lose": {"zh": "退出计数的种类：%s", "en": "Kinds that stop counting: %s"},
	"pv_shield": {"zh": "盾 %s → %s", "en": "Shield %s → %s"},
	"pv_why": {"zh": "不能交换：%s", "en": "No swap: %s"},
	"k_graft": {"zh": "交出，换它计入", "en": "Give it up for the target"},
	"k_cancel": {"zh": "取消选择", "en": "Clear choice"},
	"k_resend": {"zh": "同一次交换再发", "en": "Same swap again"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"k_cost": {"zh": "再换一次的代价", "en": "The cost of a second swap"},
	"k_cost_off": {"zh": "收起对照", "en": "Hide comparison"},
	"goal": {"zh": "目标：在 n2 亲采后，让山梨计入，同时保住黑豆这一种（6 点下战盾）。", "en": "Goal: after n2 by hand, the mountain pear counts and the black bean kind stays (6 shield next fight)."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（同样搜过、不用这张牌）：计入 %s，%s 盾", "en": "Original (the same searches, the card unused): %s, shield %s"},
	"r_mine": {"zh": "你的动作：", "en": "What you did:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"l_search": {"zh": "搜 %s：%s · 盾 %s → %s", "en": "Searched %s: %s · shield %s → %s"},
	"l_harvest": {"zh": "打开收获", "en": "a harvest opens"},
	"l_plain": {"zh": "普通点，没有收获", "en": "an ordinary point, no harvest"},
	"l_graft": {"zh": "交出 %s，%s 计入%s · 盾 %s → %s", "en": "Gave up %s, %s counts%s · shield %s → %s"},
	"l_lapse_on": {"zh": "（%s 失去资格）", "en": " (%s stops counting)"},
	"l_skip": {"zh": "不使用，离开收获", "en": "Left the harvest unused"},
	"l_end": {"zh": "结束本章 → 第 %s 章 · 盾 %s → %s", "en": "Chapter ended → chapter %s · shield %s → %s"},
	"r_given": {"zh": "读回 · 已交出：%s", "en": "Read back · given up: %s"},
	"r_target": {"zh": "以新换旧目标：%s（编号 %s）· %s · %s · %s", "en": "Swap target: %s (no. %s) · %s · %s · %s"},
	"r_target_none": {"zh": "以新换旧目标：无", "en": "Swap target: none"},
	"t_held": {"zh": "在手", "en": "held"},
	"t_away": {"zh": "不在手", "en": "not held"},
	"t_live": {"zh": "本章有效", "en": "this chapter"},
	"t_old": {"zh": "已过章", "en": "an earlier chapter"},
	"t_counts": {"zh": "靠以新换旧计入", "en": "counts by the swap"},
	"t_not": {"zh": "不再计入", "en": "no longer counts"},
	"v_title": {"zh": "判定（去 n1 之前，%s 盾）：", "en": "Verdict (before n1, shield %s):"},
	"v_met": {"zh": "达成：只交出一份新黑豆，山梨计入，黑豆这一种保住。", "en": "Met: one fresh black bean given up, the pear counts, the black bean kind stays."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_pear": {"zh": "山梨没计入", "en": "the pear does not count"},
	"g_bean": {"zh": "黑豆这一种没计入", "en": "the black bean kind does not count"},
	"g_cost": {"zh": "交出的不是恰好一份新黑豆", "en": "not exactly one fresh black bean given up"},
	"g_shield": {"zh": "差 %s 盾", "en": "%s shield short"},
	"r_replay": {"zh": "同一次交换：回到第一次结果，没有再交出", "en": "The same swap: the first result, nothing given up again"},
	"r_old_confirm": {"zh": "旧的交换（重开或退一步之前的），不认", "en": "An old swap (before a retry or a step back); refused"},
	"r_no_confirm": {"zh": "还没有交换过", "en": "No swap yet"},
	"r_two_picks": {"zh": "要先选交出的一件，再选目标（最多两件）", "en": "Choose the piece to give up, then the target (two at most)"},
	"r_no_harvest": {"zh": "现在没有打开的收获", "en": "No harvest is open"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_first": {"zh": "先去自然点收获：以新换旧只在收获时能用。", "en": "Harvest at a natural point first: the swap is only offered at a harvest."},
	"h_pear": {"zh": "缺山梨：它是获赠的，自己不计入。", "en": "The pear is missing: a gift does not count by itself."},
	"h_bean": {"zh": "缺黑豆这一种。", "en": "The black bean kind is missing."},
	"h_cost": {"zh": "交出的要恰好是一份本次新采的实物。", "en": "Exactly one piece of this harvest should be given up."},
	"h_shield": {"zh": "差 %s 盾。", "en": "%s shield short."},
	"h_give": {"zh": "能交出的：只限本次收获刚采到的实物，带来的、买来的、送的都不行。", "en": "What can be given up: only a piece found in this harvest; nothing brought, bought or given."},
	"h_aim": {"zh": "能计入的目标：原先带着、和交出的不同种、而且此刻还没计入的可种物。", "en": "What can be the target: a plantable carried before, of another kind than the piece given, not counted yet."},
	"a_title": {"zh": "再换一次的代价（接成功路线去 n1）", "en": "The cost of a second swap (on from the success path to n1)"},
	"a_before": {"zh": "n1 之后：计入 %s，%s 盾", "en": "After n1: %s, shield %s"},
	"a_preview": {"zh": "预览：交出 %s · 失去资格 %s · 新计入 %s · 退出计数 %s · 盾 %s → %s", "en": "Preview: give up %s · stops counting %s · new %s · kinds out %s · shield %s → %s"},
	"a_confirm": {"zh": "确认：计入 %s，%s 盾（交出 %s 件）", "en": "Confirm: %s, shield %s (%s given up)"},
	"a_cancel": {"zh": "取消：计入 %s，%s 盾", "en": "Cancel: %s, shield %s"},
	"a_refuse": {"zh": "%s：不生效（%s）· 盾 %s → %s · 目标 %s → %s%s", "en": "%s: refused (%s) · shield %s → %s · target %s → %s%s"},
	"a_chance": {"zh": " · 本次机会还在", "en": " · the chance stays"},
	"a_plain": {"zh": "普通点 o1", "en": "the ordinary point o1"},
	"a_fresh_aim": {"zh": "本次新物作目标", "en": "a find of this harvest as the target"},
	"a_counted": {"zh": "原目标已计入", "en": "the old target counted already"},
	"a_again": {"zh": "同轮二次提交", "en": "a second swap on the same harvest"},
	"a_own_cost": {"zh": "自带黑豆当成本", "en": "the brought black bean as the cost"},
	"a_same_kind": {"zh": "目标也选黑豆", "en": "a black bean as the target too"},
	"a_tl": {"zh": "%s：%s · 计入 %s · %s 盾 · 在手 %s 件、交出 %s 件", "en": "%s: %s · counted %s · shield %s · %s held, %s given up"},
	"s_n1": {"zh": "n1 之后", "en": "after n1"},
	"s_swap": {"zh": "换成蜜柚", "en": "swapped to the pomelo"},
	"s_resend": {"zh": "同一回调再到", "en": "the same callback again"},
	"s_end": {"zh": "章末", "en": "chapter's end"},
	"s_undo_end": {"zh": "撤销换章", "en": "chapter end undone"},
	"s_undo_swap": {"zh": "撤销交换", "en": "swap undone"},
	"s_stale": {"zh": "撤销后旧回调", "en": "an old callback after the undo"},
	"s_retry": {"zh": "重开", "en": "retry"},
	"s_ok": {"zh": "照做", "en": "done"},
}

var trial: Dictionary = {}
var message := ""
var cost_open := false
var piece_keys: Dictionary = {}
var route_keys: Dictionary = {}
var graft_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var try_key: Button = null
var cost_key: Button = null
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
static func open(host: Node, room := Vector2.ZERO) -> P07TrialGraftOfferWindow:
	if host == null:
		return null
	var w := P07TrialGraftOfferWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start()
	return w


func start() -> void:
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
	trial = T.fresh()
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
## keyboard after the rebuild ("piece:<uid>", "route:<k>", "graft", "cancel", "resend", "try", "cost")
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
		"piece":
			found = piece_keys.get(int(parts[1]), null)
		"route":
			found = _usable(route_keys.get(parts[1], null))
		"graft":
			found = _usable(graft_key)
		"cancel":
			found = _usable(cancel_key)
		"resend":
			found = _usable(resend_key)
		"try":
			found = try_key
		"cost":
			found = cost_key
	if found == null and parts[0] != "":
		found = try_key
	return found


func choose(uid: int) -> bool:
	return _apply(T.select(trial, uid), "piece:%d" % uid)


func go_search(key: String, tag: String) -> bool:
	return _apply(T.search(trial, key), "route:" + tag)


func skip() -> bool:
	return _apply(T.skip(trial), "route:skip")


func end_chapter() -> bool:
	return _apply(T.end_chapter(trial), "route:end")


func swap() -> bool:
	return _apply(T.graft(trial), "resend")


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


func toggle_cost() -> void:
	if _closed:
		return
	cost_open = not cost_open
	_focus_name = "cost"
	_refresh()
	_to_end = cost_open


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_end = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return String(_res.get("state", "")) != T.ST_MET


## The id of the last graft of this copy ("" = none)
func last_graft() -> String:
	for i in range((trial["acts"] as Array).size() - 1, -1, -1):
		var a: Array = trial["acts"][i]
		if String(a[0]) == "graft":
			return String(a[3])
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
	for k in ["fresh", "target", "give", "aim"]:
		if bool(p.get(k, false)):
			line += tx("p_" + k)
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
	return piece_name(p) if not p.is_empty() else (tx("none") if uid <= 0 else str(uid))


func row_line(row: Dictionary) -> String:
	var f := str(int(row["from"]))
	var to := str(int(row["to"]))
	match String(row["kind"]):
		"search":
			return tx("l_search") % [String(row["at"]), tx("l_harvest") if bool(row["harvest"]) else tx("l_plain"), f, to]
		"graft":
			var lapse := int(row["lapse"])
			var lp := tx("l_lapse_on") % _uid_name(lapse) if lapse > 0 else ""
			return tx("l_graft") % [_uid_name(int(row["give"])), _uid_name(int(row["uid"])), lp, f, to]
		"skip":
			return tx("l_skip")
		"end":
			return tx("l_end") % [str(int(row["ch"])), f, to]
	return String(row["kind"])


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met")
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


func given_line() -> String:
	var parts: PackedStringArray = []
	for g in _res["given"]:
		parts.append("%s %s" % [piece_name(g), str(int(g["uid"]))])
	return tx("r_given") % (sep().join(parts) if not parts.is_empty() else tx("none"))


## The A2 comparison, computed once (the same every time)
static func a2() -> Dictionary:
	if _a2.is_empty():
		_a2 = {"swap": S.swap(), "refusals": S.refusals(), "timeline": S.timeline()}
	return _a2


static func tid(uid: int) -> String:
	return tx("none") if uid <= 0 else str(uid)


func cost_lines() -> Array[String]:
	var a := a2()
	var sw: Dictionary = a["swap"]
	var pv: Dictionary = sw["preview"]
	var out: Array[String] = [tx("a_title")]
	out.append(tx("a_before") % [names(sw["before"]["ids"]), str(int(sw["before"]["shield"]))])
	out.append(tx("a_preview") % [item(String(pv["give_id"])), item(String(pv["lapse_id"])), item(String(pv["id"])), names(pv["lose"]),
		str(int(pv["from"])), str(int(pv["to"]))])
	out.append(tx("a_confirm") % [names(sw["confirm"]["ids"]), str(int(sw["confirm"]["shield"])), str(int(sw["confirm"]["given"]))])
	out.append(tx("a_cancel") % [names(sw["cancel"]["ids"]), str(int(sw["cancel"]["shield"]))])
	for r in a["refusals"]:
		var d: Dictionary = r
		out.append(tx("a_refuse") % [tx("a_" + String(d["key"])), reason(String(d["why"])), str(int(d["shield"][0])),
			str(int(d["shield"][1])), tid(int(d["target"][0])), tid(int(d["target"][1])), tx("a_chance") if bool(d["chance"]) else ""])
	for r in a["timeline"]:
		var d: Dictionary = r
		var why := String(d["why"])
		out.append(tx("a_tl") % [tx("s_" + String(d["step"])), reason(why) if why != "" else tx("s_ok"), names(d["ids"]),
			str(int(d["shield"])), str(int(d["held"])), str(int(d["given"]))])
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
	piece_keys.clear()
	route_keys.clear()
	var sel: Array = trial["sel"]
	var here := String(_res["here"])
	_line_in(_list, tx("known") % [str(int(_res["chapter"])), tx("start") if here == "start" else here, cards_text(_res["held"])], 15, INK)
	_line_in(_list, tx("g_route"), 17, GOLD)
	var rt := _flow(_list, "Route")
	route_keys["wild"] = _key(rt, tx("k_wild"), func(): go_search(T.WILD, "wild"))
	route_keys["next"] = _key(rt, tx("k_next"), func(): go_search(T.NEXT, "next"))
	route_keys["plain"] = _key(rt, tx("k_plain"), func(): go_search("o1", "plain"))
	route_keys["skip"] = _key(rt, tx("k_skip"), skip, (_res["harvest"] as Array).is_empty())
	route_keys["end"] = _key(rt, tx("k_end"), end_chapter)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	var fl := _flow(_list, "Pieces")
	for p in _res["pieces"]:
		var d: Dictionary = p
		if not bool(d["held"]):
			continue
		var at := int(d["uid"])
		piece_keys[at] = _chip(fl, piece_name(d), sel.has(at), func(): choose(at))
	for p in _res["pieces"]:
		_line_in(_list, piece_line(p), 14, DIM)
	_line_in(_list, tx("status") % [names(_res["ids"]), str(int(_res["shield"]))], 15, INK)
	var hv: Array = _res["harvest"]
	if hv.is_empty():
		_line_in(_list, tx("harvest_none"), 15, DIM)
	else:
		var parts: PackedStringArray = []
		for u in hv:
			parts.append(_uid_name(int(u)))
		_line_in(_list, tx("harvest") % [sep().join(parts), tx("h_used") if bool(_res["harvest_used"]) else tx("h_free")], 15, INK)
	if not sel.is_empty():
		_line_in(_list, tx("sel") % [_uid_name(int(sel[0])), _uid_name(int(sel[1])) if sel.size() > 1 else tx("none")], 15, INK)
	var pv: Dictionary = _res["preview"]
	if not pv.is_empty():
		if String(pv["why"]) != "":
			_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
		else:
			_line_in(_list, tx("pv_give") % _uid_name(int(pv["give"])), 15, INK)
			_line_in(_list, tx("pv_lapse") % _uid_name(int(pv["lapse"])), 15, INK)
			_line_in(_list, tx("pv_aim") % _uid_name(int(pv["uid"])), 15, INK)
			_line_in(_list, tx("pv_lose") % names(pv["lose"]), 15, INK)
			_line_in(_list, tx("pv_shield") % [str(int(pv["from"])), str(int(pv["to"]))], 15, INK)
	var ar := _flow(_list, "Acts")
	graft_key = _key(ar, tx("k_graft"), swap, sel.size() != 2)
	cancel_key = _key(ar, tx("k_cancel"), cancel, sel.is_empty())
	resend_key = _key(ar, tx("k_resend"), resend, last_graft() == "")
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tr_row, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	cost_key = _key(tr_row, tx("k_cost_off") if cost_open else tx("k_cost"), toggle_cost)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["orig"]
	_line_in(_right, tx("r_orig") % [names(o["ids"]), str(int(o["shield"]))], 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	_line_in(_right, given_line(), 15, INK)
	_line_in(_right, target_line(), 15, INK)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, tx("v_title") % str(int(_res["a1_shield"])), 15, GOLD)
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)
	if cost_open:
		for line in cost_lines():
			_line_in(_right, line, 14, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty() and (trial["sel"] as Array).is_empty()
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
