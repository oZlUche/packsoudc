## P07-L2-15 the theft pool practice window: steal hand by hand from an enemy's locked loot, with the rates, the mark's
## hint, Eye for Loot (two shown, one taken), Case the Mark and the target's insight. Marked "practice only".
## Left: the encounter (face E1 / E2 / E3, leave, win), the steal (the page's rate line, steal, the mark's hint), the
## offer (one key per item shown, then drop what was taken), the cards and the target (Eye for Loot, Case the Mark
## copies, insight, mark, hidden enemy info), and the checks (the same request again, the same steal picked again or
## the other item, save, load, chances refilled or emptied).
## Right: the chances, the encounter and the next hand, this steal's offer, what was taken (cells this encounter), what
## is still in the pool (shown only because this is practice), the win's loot, the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) closes the window (a pending offer stays, as a real page).
## Nothing is saved outside the window. Opened by tools/p07/p07_theft_pool.gd and tests.
class_name P07TheftPoolWindow
extends Window

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const HIST_MAX := 16

const TEXT := {
	"title": {"zh": "偷取 · 原掉落锁定与眼力选物（演练）", "en": "Steal · locked loot and Eye for Loot (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 敌人、掉落和取样都是样本", "en": "Practice only, no real run · enemies, loot and rolls are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_enc": {"zh": "接敌", "en": "Encounter"},
	"k_e": {"zh": "面对 %s", "en": "Face %s"},
	"k_leave_free": {"zh": "逃跑（免费）", "en": "Flee (free)"},
	"k_leave_slip": {"zh": "溜走（耗 1 次）", "en": "Slip away (1 Wits)"},
	"k_win": {"zh": "打赢", "en": "Win the fight"},
	"g_steal": {"zh": "偷取", "en": "Steal"},
	"k_steal": {"zh": "偷取（耗 1 次）", "en": "Steal (1 Wits)"},
	"k_mark": {"zh": "看暗记", "en": "Read the mark"},
	"forced": {"zh": "失手了：只能开战", "en": "Caught: only the fight is left"},
	"g_offer": {"zh": "第 %d 手：选一件", "en": "Steal %d: take one"},
	"offer_item": {"zh": "%s · %d 格", "en": "%s · %d cells"},
	"k_drop": {"zh": "丢掉 %s", "en": "Drop %s"},
	"g_cards": {"zh": "牌与目标", "en": "Cards and the target"},
	"k_eye": {"zh": "眼力", "en": "Eye for Loot"},
	"k_case": {"zh": "踩点 %d 份", "en": "Case the Mark ×%d"},
	"k_insight": {"zh": "目标有洞察", "en": "Target has insight"},
	"k_marks": {"zh": "暗记", "en": "Mark"},
	"k_hidden": {"zh": "敌情隐藏", "en": "Enemy info hidden"},
	"g_check": {"zh": "重复与读档", "en": "Repeats and saves"},
	"k_same": {"zh": "同一请求再发", "en": "Same request again"},
	"k_pick_same": {"zh": "同一手再选同一件", "en": "Same pick again"},
	"k_pick_other": {"zh": "同一手改选另一件", "en": "Pick the other one"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读档", "en": "Load"},
	"k_refill": {"zh": "次数补满（样本）", "en": "Refill Wits (sample)"},
	"k_zero": {"zh": "次数清零（样本）", "en": "Empty Wits (sample)"},
	"status": {"zh": "随机应变 %d（样本）· 遭遇 %d · %s · %s", "en": "Wits %d (sample) · encounter %d · %s · %s"},
	"no_foe": {"zh": "未接敌", "en": "no enemy"},
	"next": {"zh": "下一手：第 %d 手 · %s", "en": "Next: steal %d · %s"},
	"g_hand": {"zh": "这一手", "en": "This steal"},
	"hand_line": {"zh": "第 %d 手 %d%% · 取样 %d · %s", "en": "Steal %d at %d%% · roll %d · %s"},
	"landed": {"zh": "偷到了", "en": "landed"},
	"caught": {"zh": "失手", "en": "caught"},
	"g_taken": {"zh": "已拿到", "en": "Taken"},
	"taken_line": {"zh": "遭遇 %d · 第 %d 手 · %s · %d 格%s", "en": "Encounter %d · steal %d · %s · %d cells%s"},
	"dropped": {"zh": "（已丢掉）", "en": " (dropped)"},
	"cells_enc": {"zh": "本场偷到的原始格数：%d", "en": "Original cells stolen this encounter: %d"},
	"g_pool": {"zh": "还在池里（演练才看得到）", "en": "Still in the pool (shown only in practice)"},
	"g_out": {"zh": "不进池", "en": "Never in the pool"},
	"out_line": {"zh": "%s：%s", "en": "%s: %s"},
	"g_won": {"zh": "打赢所得（原物去掉已拿走的）", "en": "The win's loot (the original loot less what was taken)"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"none": {"zh": "无", "en": "none"},
	"m_ok": {"zh": "完成", "en": "Done"},
	"m_no": {"zh": "不行：%s", "en": "Not possible: %s"},
	"m_replay": {"zh": "同一请求，结果不变", "en": "Same request, same result"},
	"m_saved": {"zh": "已存档", "en": "Saved"},
	"m_mark": {"zh": "暗记：第一手的第一件大小为「%s」", "en": "Mark: the first steal's first item is %s"},
	"stage_none": {"zh": "未接敌", "en": "no encounter"}, "stage_page": {"zh": "战前", "en": "before the fight"},
	"stage_forced": {"zh": "强制迎战", "en": "caught"}, "stage_done": {"zh": "已离开", "en": "left"},
	"stage_won": {"zh": "已打赢", "en": "won"},
	"x_busy_enc": {"zh": "先结束这次接敌", "en": "finish this encounter first"},
	"x_defeated": {"zh": "这个敌人已经打败了", "en": "that enemy is beaten"},
	"x_not_page": {"zh": "不在战前页", "en": "not before a fight"},
	"x_no_enc": {"zh": "还没接敌", "en": "no enemy faced"},
	"x_forced": {"zh": "失手后不能再偷", "en": "no more steals after being caught"},
	"x_no_q": {"zh": "还没有请求", "en": "no request yet"},
	"x_no_pick": {"zh": "还没选过", "en": "nothing picked yet"},
	"x_no_save": {"zh": "还没存档", "en": "nothing saved"},
	"h_face": {"zh": "接敌 #%d：%s", "en": "Encounter #%d: %s"},
	"h_leave": {"zh": "#%d 离开，付 %d，剩 %d", "en": "#%d left, paid %d, %d left"},
	"h_won": {"zh": "#%d 打赢，原物剩下 %d 件按原样结算", "en": "#%d won, %d items of the original loot settle as usual"},
	"h_steal": {"zh": "#%d 第 %d 手 %d%%（取样 %d）：%s，剩 %d", "en": "#%d steal %d at %d%% (roll %d): %s, %d left"},
	"h_empty": {"zh": "#%d 没有可偷的，不付", "en": "#%d nothing to steal, nothing paid"},
	"h_pick": {"zh": "#%d 第 %d 手拿了 %s", "en": "#%d steal %d took %s"},
	"h_drop": {"zh": "#%d 丢掉 %s（不回池）", "en": "#%d dropped %s (not back in the pool)"},
	"h_mark": {"zh": "#%d 暗记：%s", "en": "#%d mark: %s"},
	"h_refill": {"zh": "次数补到 %d（样本）", "en": "Wits refilled to %d (sample)"},
	"h_zero": {"zh": "次数清零（样本）", "en": "Wits emptied (sample)"},
	"h_load": {"zh": "读档", "en": "Loaded"},
}

var practice: P07TheftPoolPractice = null
var message := ""
var enc_keys: Dictionary = {}
var steal_keys: Dictionary = {}
var offer_keys: Dictionary = {}
var card_keys: Dictionary = {}
var check_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func why_text(why: String) -> String:
	if TEXT.has("x_" + why):
		return tx("x_" + why)
	return H.text(why, lang())


static func item_name(id: String) -> String:
	var d := R.item_def(id)
	return Names.of(d, UiText.lang) if d != null else id


func key_name(k: String) -> String:
	var e := P.entry(practice.cur(), k) if practice.facing() != "" else {}
	if e.is_empty():
		for which in practice.pools:
			e = P.entry(practice.pools[which], k)
			if not e.is_empty():
				break
	return "%s #%d" % [item_name(String(e.get("id", k))), int(e.get("uid", 0))] if not e.is_empty() else k


static func open(host: Node) -> P07TheftPoolWindow:
	if host == null:
		return null
	var w := P07TheftPoolWindow.new()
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
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	restart()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
func restart() -> void:
	if _closed:
		return
	practice = R.open()
	message = ""
	_refresh()


## Show the result of a practice step
func _did(step: Dictionary) -> Dictionary:
	message = _result_text(step)
	_refresh()
	return step


func _result_text(step: Dictionary) -> String:
	var res: Dictionary = step.get("res", {})
	if bool(res.get("replay", false)):
		return tx("m_replay")
	if not bool(step.get("ok", false)):
		return tx("m_no") % why_text(String(step.get("why", "")))
	if res.has("tier") and String(res["tier"]) != "":
		return tx("m_mark") % P.text(String(res["tier"]), lang())
	if res.has("hit"):
		return tx("hand_line") % [int(res["hand"]), int(res["pct"]), int(res["roll"]), tx("landed") if bool(res["hit"]) else tx("caught")]
	return tx("m_ok")


func face(which: String) -> Dictionary:
	return _did(practice.face(which))


func leave_now() -> Dictionary:
	return _did(practice.leave())


func win_now() -> Dictionary:
	return _did(practice.win())


func steal_now() -> Dictionary:
	return _did(practice.steal())


func mark_now() -> Dictionary:
	return _did(practice.mark())


func pick(k: String) -> Dictionary:
	return _did(practice.pick(k))


func pick_again(other: bool) -> Dictionary:
	return _did(practice.pick_again(other))


func drop_now() -> Dictionary:
	return _did(practice.drop_last())


func resend_same() -> Dictionary:
	return _did(practice.resend_same())


func toggle(what: String) -> void:
	match what:
		"eye":
			practice.toggle_eye()
		"case":
			practice.next_case()
		"insight":
			practice.toggle_insight()
		"marks":
			practice.toggle_mark()
		"hidden":
			practice.toggle_hidden()
	message = tx("m_ok")
	_refresh()


func save_now() -> void:
	practice.save()
	message = tx("m_saved")
	_refresh()


func load_now() -> Dictionary:
	return _did(practice.load_saved())


func refill() -> void:
	practice.refill()
	message = tx("m_ok")
	_refresh()


func zero() -> void:
	practice.zero()
	message = tx("m_ok")
	_refresh()


func go_back() -> void:
	close_window()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func status_lines() -> Array[String]:
	var res: Array[String] = []
	var who := practice.facing()
	res.append(tx("status") % [practice.left, int(practice.enc.get("no", 0)), who if who != "" else tx("no_foe"), tx("stage_" + practice.stage())])
	if who != "" and practice.stage() in ["page", "forced"]:
		res.append(tx("next") % [H.next_hand(practice.cur()), H.rate_text(practice.cur(), practice.case_n, practice.insight, lang())])
	return res


func hand_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.facing() == "":
		return res
	var s := practice.cur()
	var rec := H.hand_rec(s, int(s["hand"]))
	if rec.is_empty():
		return res
	res.append(tx("hand_line") % [int(rec["hand"]), int(rec["pct"]), int(rec["roll"]), tx("landed") if bool(rec["hit"]) else tx("caught")])
	for k in rec["offer"]:
		var mark := " ←" if String(rec["pick"]) == String(k) else ""
		res.append("· " + tx("offer_item") % [key_name(String(k)), int(P.entry(s, String(k))["cells"])] + mark)
	return res


func taken_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.facing() == "":
		return res
	var s := practice.cur()
	for raw in s["taken"]:
		var tk := raw as Dictionary
		var k := String(tk["key"])
		res.append(tx("taken_line") % [int(tk["enc"]), int(tk["hand"]), key_name(k), int(tk["cells"]), tx("dropped") if k in (s["dropped"] as Array) else ""])
	if practice.stage() in ["page", "forced", "done"]:
		res.append(tx("cells_enc") % P.taken_cells(s, int(practice.enc["no"])))
	return res


func pool_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.facing() == "":
		return res
	for e in P.remaining(practice.cur()):
		res.append("· " + tx("offer_item") % [key_name(String(e["key"])), int(e["cells"])])
	return res


func out_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.facing() == "":
		return res
	for o in practice.cur()["out"]:
		res.append(tx("out_line") % [key_name(String(o["key"])), P.text(String(o["why"]), lang())])
	return res


func won_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.stage() != "won":
		return res
	for e in practice.won_loot:
		res.append("· %s #%d" % [item_name(String(e["id"])), int(e["uid"])])
	return res


func hist_line(h: Array) -> String:
	var tag := String(h[0])
	match tag:
		"face":
			return tx("h_face") % [int(h[1]), String(h[2])]
		"leave":
			return tx("h_leave") % [int(h[1]), int(h[2]), int(h[3])]
		"won":
			return tx("h_won") % [int(h[1]), int(h[2])]
		"steal":
			return tx("h_steal") % [int(h[1]), int(h[2]), int(h[3]), int(h[4]), tx("landed") if bool(h[5]) else tx("caught"), int(h[6])]
		"empty":
			return tx("h_empty") % int(h[1])
		"pick":
			return tx("h_pick") % [int(h[1]), int(h[2]), key_name(String(h[3]))]
		"drop":
			return tx("h_drop") % [int(h[1]), key_name(String(h[2]))]
		"mark":
			var tier := String(h[2])
			return tx("h_mark") % [int(h[1]), P.text(tier, lang()) if tier != "" else P.text(String(h[3]), lang())]
		"refill":
			return tx("h_refill") % int(h[1])
		"zero", "load":
			return tx("h_" + tag)
	return tag


func hist_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = practice.log_lines
	var from := maxi(0, all.size() - HIST_MAX)
	for i in range(from, all.size()):
		res.append("%d. %s" % [i + 1, hist_line(all[i])])
	return res


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var res: Array = []
	if box == null:
		return ""
	for nd in box.find_children("*", "", true, false):
		if nd is Label:
			res.append((nd as Label).text)
		elif nd is Button:
			res.append((nd as Button).text)
	return "\n".join(res)
#endregion


#region drawing
func _line_in(box: Node, line: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = line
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


func _chip(flow: HFlowContainer, label: String, cb: Callable, disabled: bool = false, on: bool = false) -> Button:
	var b := StoneChip.make(label, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	b.disabled = disabled
	flow.add_child(b)
	return b


func _all_keys() -> Array:
	return [["e", enc_keys], ["s", steal_keys], ["o", offer_keys], ["c", card_keys], ["k", check_keys]]


## The keys shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in _all_keys():
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func _enc_group() -> void:
	_line_in(_list, tx("g_enc"), 17, GOLD)
	var f := _flow(_list, "Enc")
	var busy := practice.stage() in ["page", "forced"]
	for which in R.ENEMIES:
		enc_keys[which] = _chip(f, tx("k_e") % which, face.bind(which), busy or which in practice.defeated)
	if practice.stage() == "page":
		var stolen := int(practice.enc["stolen"]) > 0
		var picking := H.open_hand(practice.cur()) > 0
		enc_keys["leave"] = _chip(f, tx("k_leave_slip") if stolen else tx("k_leave_free"), leave_now, picking or (stolen and practice.left < 1))
	if busy:
		enc_keys["win"] = _chip(f, tx("k_win"), win_now, H.open_hand(practice.cur()) > 0)


func _steal_group() -> void:
	if not practice.stage() in ["page", "forced"]:
		return
	var s := practice.cur()
	_line_in(_list, tx("g_steal"), 17, GOLD)
	if practice.stage() == "forced":
		_line_in(_list, tx("forced"), 15, WARN)
		return
	_line_in(_list, H.rate_text(s, practice.case_n, practice.insight, lang()), 15, INK)
	var f := _flow(_list, "Steal")
	var why := ""
	if H.open_hand(s) > 0:
		why = H.X_BUSY
	elif P.known_empty(s):
		why = H.X_EMPTY     # 没请求过时没货和有货一样显示；查空过或拿完最后一件才说明
	elif practice.left < 1:
		why = H.X_LEFT
	steal_keys["steal"] = _chip(f, tx("k_steal"), steal_now, why == H.X_BUSY)
	steal_keys["mark"] = _chip(f, tx("k_mark"), mark_now, practice.marks <= 0)
	if why != "":
		_line_in(_list, why_text(why), 13, DIM)


func _offer_group() -> void:
	if practice.facing() == "":
		return
	var s := practice.cur()
	var h := H.open_hand(s)
	if h > 0:
		_line_in(_list, tx("g_offer") % h, 17, WARN)
		var f := _flow(_list, "Offer")
		for k in H.hand_rec(s, h)["offer"]:
			offer_keys[String(k)] = _chip(f, tx("offer_item") % [key_name(String(k)), int(P.entry(s, String(k))["cells"])], pick.bind(String(k)))
		_reveal_at = f
		return
	if not practice.last_pick.is_empty() and practice.stage() in ["page", "forced"]:
		var k := String(practice.last_pick[1])
		if P._taken_at(s, k) >= 0 and not k in (s["dropped"] as Array):
			var f := _flow(_list, "Drop")
			offer_keys["drop"] = _chip(f, tx("k_drop") % key_name(k), drop_now)


func _card_group() -> void:
	_line_in(_list, tx("g_cards"), 17, GOLD)
	var f := _flow(_list, "Cards")
	card_keys["eye"] = _chip(f, tx("k_eye"), toggle.bind("eye"), false, practice.eye)
	card_keys["case"] = _chip(f, tx("k_case") % practice.case_n, toggle.bind("case"), false, practice.case_n > 0)
	card_keys["insight"] = _chip(f, tx("k_insight"), toggle.bind("insight"), false, practice.insight)
	card_keys["marks"] = _chip(f, tx("k_marks"), toggle.bind("marks"), false, practice.marks > 0)
	card_keys["hidden"] = _chip(f, tx("k_hidden"), toggle.bind("hidden"), false, practice.hidden)


func _check_group() -> void:
	_line_in(_list, tx("g_check"), 17, GOLD)
	var f := _flow(_list, "Check")
	var none := practice.last_pick.is_empty()
	check_keys["same"] = _chip(f, tx("k_same"), resend_same, practice.last_q.is_empty())
	check_keys["pick_same"] = _chip(f, tx("k_pick_same"), pick_again.bind(false), none)
	check_keys["pick_other"] = _chip(f, tx("k_pick_other"), pick_again.bind(true), none)
	check_keys["save"] = _chip(f, tx("k_save"), save_now)
	check_keys["load"] = _chip(f, tx("k_load"), load_now, practice.saved == "")
	check_keys["refill"] = _chip(f, tx("k_refill"), refill)
	check_keys["zero"] = _chip(f, tx("k_zero"), zero)


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	_reveal_at = null
	_enc_group()
	_steal_group()
	_offer_group()
	_card_group()
	_check_group()


func _section(title_key: String, lines: Array[String], px: int, ink: Color) -> void:
	if lines.is_empty():
		return
	_line_in(_right, tx(title_key), 17, GOLD)
	for line in lines:
		_line_in(_right, line, px, ink)


func _refresh_right() -> void:
	_clear(_right)
	if message != "":
		_line_in(_right, message, 17, GOLD)
	for line in status_lines():
		_line_in(_right, line, 15, INK)
	_section("g_hand", hand_lines(), 13, INK)
	_section("g_taken", taken_lines(), 13, INK)
	_section("g_pool", pool_lines(), 13, INK)
	_section("g_out", out_lines(), 13, DIM)
	_section("g_won", won_lines(), 13, INK)
	_section("g_hist", hist_lines(), 13, DIM)


func _refresh() -> void:
	if _closed or _list == null:
		return
	var keys := chips()
	var focused := ""
	for k in keys:
		var b := keys[k] as Control
		if is_instance_valid(b) and b.has_focus():
			focused = k
	_refresh_list()
	_refresh_right()
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := _list.get_parent() as ScrollContainer
	if _reveal_at != null and is_instance_valid(_reveal_at):
		sc.ensure_control_visible(_reveal_at)
#endregion
