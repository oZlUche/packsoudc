## P07-T20 ransom window ("求饶时保住贵重品"). Marked "practice only", a constructed asking price. Left: the sample
## (plain, wallet 39, zero Wits, asking 2, one short, equal values), what is known (asking price, wallet, Wits, both cards
## held, the two goods and their values), the scale: one key per good (put it on / take it off, in the order put),
## [Swap order], the Haggle chip, [Beg…] (a quote: nothing booked) with [Confirm] / [Cancel], after a request [Send
## again] / [Read back] / [New request], and [Try it] to open the goal. Right: the original copy (B alone), the preview
## (asking, goods, Negotiation's extra, Haggle, still to pay, overflow, Wits to spend), the deal's receipt and where each
## good goes (a practice reckoning), the request log, then (goal open) met or what is missing. [Hint] adds one level.
## [Retry], [Undo], [Back] (focus goes back to the opener).
class_name P07TrialRansomWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_ransom.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "败后求饶 · 保住贵重品（演练）", "en": "Begging after a loss · keep the valuable one (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 报价为构造输入", "en": "Practice only · no score or reward · a constructed asking price"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_plain": {"zh": "原样", "en": "Plain"},
	"s_c39": {"zh": "钱包 39", "en": "Wallet 39"},
	"s_zero": {"zh": "没有余量", "en": "No Wits"},
	"s_p2": {"zh": "开价 2", "en": "Asking 2"},
	"s_gap1": {"zh": "只差一点", "en": "Just short"},
	"s_same": {"zh": "两件同价", "en": "Equal values"},
	"known": {"zh": "已知：原报价 %s（构造），钱包 %s 金，随机应变 %s 次；持谈判、讨个价。手上只有两件可抵的普通物：%s。",
		"en": "Known: asking %s (constructed), %s gold in the wallet, %s Wits; holds Negotiation and Haggle. Only two ordinary goods can pay: %s."},
	"good": {"zh": "%s（估价 %s）", "en": "%s (value %s)"},
	"g_scale": {"zh": "天平（按放入先后）", "en": "Scale (in the order put)"},
	"k_put": {"zh": "放上 %s · 估价 %s", "en": "Put %s · value %s"},
	"k_off": {"zh": "取回 %s · 第 %s 个放入", "en": "Take back %s · put %s"},
	"k_swap": {"zh": "调换顺序", "en": "Swap order"},
	"c_haggle": {"zh": "讨个价", "en": "Haggle"},
	"k_ask": {"zh": "求饶成交…", "en": "Beg…"},
	"k_confirm": {"zh": "确认成交", "en": "Confirm"},
	"k_cancel": {"zh": "取消", "en": "Cancel"},
	"k_resend": {"zh": "再发一次", "en": "Send again"},
	"k_read": {"zh": "存档读回", "en": "Read back"},
	"k_new": {"zh": "新请求", "en": "New request"},
	"ask": {"zh": "报价：实付 %s 金，扣随机应变 %s 次。确认才记账，取消不扣。", "en": "Quote: pay %s gold, spend %s Wits. Booked only on confirm; cancel costs nothing."},
	"ask_stale": {"zh": "天平变了，这份报价失效，请取消后重新报价。", "en": "The scale changed: this quote is stale. Cancel and ask again."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：成交，留下原来那件 %s，实付 0 金。", "en": "Goal: close the deal, keep the original %s, and pay 0 gold."},
	"k_retry": {"zh": "重开副本", "en": "Reopen"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_orig": {"zh": "原样（只交 %s，不讨价）：抵 %s，实付 %s，余量 %s，%s", "en": "Original (%s alone, no haggle): counts %s, pays %s, Wits left %s, %s"},
	"r_mine": {"zh": "你的副本：钱包 %s · 余量 %s", "en": "Your copy: wallet %s · Wits %s"},
	"r_tray": {"zh": "托盘：%s", "en": "Scale: %s"},
	"r_empty": {"zh": "空", "en": "empty"},
	"r_price": {"zh": "开价 %s", "en": "Asking %s"},
	"r_items": {"zh": "实物原价合计 %s", "en": "Goods at value %s"},
	"r_neg": {"zh": "谈判：%s 多抵 %s（原价最高的一件）", "en": "Negotiation: %s counts %s more (the highest value)"},
	"r_neg_none": {"zh": "谈判：托盘上没有可加抵的", "en": "Negotiation: nothing on the scale to add to"},
	"r_need": {"zh": "不讨价还需补 %s 金", "en": "Without haggling: %s gold to pay"},
	"r_haggle_on": {"zh": "讨个价开着：按原报价可抵 %s，实际再省 %s 金，扣随机应变 1 次", "en": "Haggle on: counts %s on the asking price, really saves %s gold, spends 1 Wits"},
	"r_pay": {"zh": "这样成交：实付 %s 金，扣随机应变 %s 次", "en": "Dealing so: pay %s gold, spend %s Wits"},
	"r_waste": {"zh": "多抵的 %s 不找零", "en": "%s over, no change"},
	"r_short": {"zh": "钱包只有 %s，不够付", "en": "Only %s in the wallet: not enough"},
	"r_receipt": {"zh": "成交（请求 %s）：交出 %s，实付 %s 金", "en": "Dealt (request %s): handed %s, paid %s gold"},
	"r_fate": {"zh": "去向（按回执演练推算，没有真的移动物品）：%s", "en": "Where they go (reckoned from the receipt; nothing really moved): %s"},
	"f_handed": {"zh": "%s 交出", "en": "%s handed"},
	"f_kept": {"zh": "%s 留下", "en": "%s kept"},
	"r_log": {"zh": "请求 %s · %s · %s · 原物 %s · 余额 %s · 余量 %s", "en": "Request %s · %s · %s · goods %s · wallet %s · Wits %s"},
	"l_confirm": {"zh": "确认", "en": "confirm"},
	"l_resend": {"zh": "重发", "en": "resend"},
	"l_reload": {"zh": "读回后再发", "en": "after read-back"},
	"l_new": {"zh": "新请求", "en": "new"},
	"l_ok": {"zh": "成交", "en": "dealt"},
	"l_replay": {"zh": "回首次结果，没再交物、没再扣", "en": "first result back, nothing handed or spent again"},
	"l_no": {"zh": "没成交：%s", "en": "no deal: %s"},
	"v_met": {"zh": "达成：成交，留下 %s，实付 0。", "en": "Met: dealt, %s kept, 0 paid."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_deal": {"zh": "还没成交", "en": "no deal yet"},
	"g_lost": {"zh": "交出了 %s", "en": "%s handed over"},
	"g_paid": {"zh": "付了 %s 金", "en": "%s gold paid"},
	"r_bad": {"zh": "做不到", "en": "Not possible"},
	"r_dup": {"zh": "这一件已经在天平上", "en": "Already on the scale"},
	"r_not_on": {"zh": "这一件不在天平上", "en": "Not on the scale"},
	"r_no_swap": {"zh": "天平上要有两件才能调换", "en": "Two on the scale to swap"},
	"r_dealt": {"zh": "这份副本已经成交，只能重开副本", "en": "This copy has dealt: only a reopen"},
	"r_no_quote": {"zh": "还没报价", "en": "No quote yet"},
	"r_stale": {"zh": "天平变了，报价失效", "en": "The scale changed: the quote is stale"},
	"r_no_req": {"zh": "还没发过请求", "en": "No request sent yet"},
	"r_no_act": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_deal": {"zh": "缺：还没成交（按现在的摆法要付 %s 金，钱包 %s）。", "en": "Missing: no deal yet (this scale pays %s gold; wallet %s)."},
	"h_lost": {"zh": "缺：%s 交出去了。", "en": "Missing: %s was handed over."},
	"h_paid": {"zh": "缺：付了 %s 金。", "en": "Missing: %s gold paid."},
	"h_neg": {"zh": "谈判只给托盘上原价最高的一件多抵 %s%%（向下取整），同价给先放的一件。", "en": "Negotiation adds %s%% (rounded down) to the highest-valued good on the scale only; on a tie, the first put."},
	"h_haggle": {"zh": "讨个价按原报价算：%s%% × %s = %s，实际只省到还欠的那么多；抵足了就不用开。", "en": "Haggle counts on the asking price: %s%% × %s = %s; it saves no more than is still owed, and is not needed once covered."},
	"h_now": {"zh": "现在：实物 %s + 谈判 %s，不讨价还欠 %s，讨价能省 %s。", "en": "Now: goods %s + Negotiation %s, %s owed without haggling, Haggle saves %s."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var put_keys: Dictionary = {}
var swap_key: Button = null
var haggle_key: Button = null
var ask_key: Button = null
var confirm_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var read_key: Button = null
var new_key: Button = null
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
static func open(host: Node, sample := T.S_PLAIN, room := Vector2.ZERO) -> P07TrialRansomWindow:
	if host == null:
		return null
	var w := P07TrialRansomWindow.new()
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
## keyboard after the rebuild ("put:<key>", "swap", "haggle", "ask", "confirm", "sample:<k>", "try")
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
	var fallback: Control = _usable(ask_key) if _usable(ask_key) != null else try_key
	match parts[0]:
		"put":
			var k := _usable(put_keys.get(parts[1], null))
			return k if k != null else fallback
		"swap":
			return _usable(swap_key) if _usable(swap_key) != null else fallback
		"haggle":
			return _usable(haggle_key) if _usable(haggle_key) != null else fallback
		"ask":
			return _usable(confirm_key) if _usable(confirm_key) != null else fallback
		"confirm":
			return _usable(resend_key) if _usable(resend_key) != null else fallback
		"sample":
			return sample_keys.get(parts[1], null)
		"try":
			return try_key
	return null


## Put a good on the scale, or take it back if it is on
func press_good(key: String) -> bool:
	var on := (_res.get("tray", []) as Array).has(key)
	return _apply(T.take_off(trial, key) if on else T.put(trial, key), "put:" + key)


func put(key: String) -> bool:
	return _apply(T.put(trial, key), "put:" + key)


func swap() -> bool:
	return _apply(T.swap(trial), "swap")


func toggle_haggle() -> bool:
	return _apply(T.haggle(trial), "haggle")


func ask() -> bool:
	return _apply(T.ask(trial), "ask")


func confirm() -> bool:
	return _apply(T.confirm(trial), "confirm")


func cancel() -> bool:
	return _apply(T.cancel(trial), "try")


func resend() -> bool:
	return _apply(T.resend(trial), "confirm")


func read_back() -> bool:
	return _apply(T.read_back(trial), "confirm")


func send_new() -> bool:
	return _apply(T.send_new(trial), "confirm")


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial))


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
	if why.begins_with(T.W_HAGGLE):
		return M.text(why.substr(T.W_HAGGLE.length()), lang())
	var key := "r_" + why
	if TEXT.has(key):
		return tx(key)
	var t := M.text(why, lang())
	return t if not t.contains("%d") else t.replace("%d", "?")


static func item_name(id: String) -> String:
	var d := P.item_def(id)
	return Names.of(d, lang()) if d != null else id


## A good's name with its letter, e.g. "铜锭 A"
static func good_name(key: String) -> String:
	return "%s %s" % [item_name(String(T.ITEM_IDS[key])), key.left(1)]


static func names_of(keys: Array) -> String:
	if keys.is_empty():
		return tx("r_empty")
	return ("、" if lang() == "zh" else ", ").join(PackedStringArray(keys.map(func(k): return good_name(String(k)))))


func result() -> Dictionary:
	return _res


func fate_line(side: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in T.KEYS:
		parts.append(tx("f_handed" if String(side["fate"][k]) == "handed" else "f_kept") % good_name(k))
	return ("，" if lang() == "zh" else ", ").join(parts)


func original_line() -> String:
	var o: Dictionary = _res["original"]
	return tx("r_orig") % [good_name(T.TARGET), str(int(o["credit"])), str(int(o["pay"])), str(int(o["left"])), fate_line(o)]


func preview_lines() -> Array[String]:
	var p: Dictionary = _res["preview"]
	var out: Array[String] = []
	out.append(tx("r_tray") % names_of(_res["tray"]))
	out.append(tx("r_price") % str(int(p["price"])))
	out.append(tx("r_items") % str(int(p["items"])))
	if String(p["top_key"]) != "" and int(p["neg_extra"]) > 0:
		out.append(tx("r_neg") % [good_name(String(p["top_key"])), str(int(p["neg_extra"]))])
	else:
		out.append(tx("r_neg_none"))
	out.append(tx("r_need") % str(int(p["need_plain"])))
	if int(p["use"]) == 1:
		out.append(tx("r_haggle_on") % [str(M.part(int(p["price"]), M.HAGGLE_PCT)), str(int(p["savings"]))])
	else:
		out.append(tx("c_haggle") + ("：" if lang() == "zh" else ": ") + M.haggle_line(p, lang()))
	out.append(tx("r_pay") % [str(int(p["coins"])), str(int(p["use"]))])
	# the goods' own overflow (the module's waste also counts Haggle's unused part, e.g. 39 when only 1 was owed)
	var over := maxi(0, int(p["credit"]) - int(p["price"]))
	if over > 0:
		out.append(tx("r_waste") % str(over))
	if not bool(p["ok"]):
		out.append(tx("r_short") % str(int(_res["coins"])))
	return out


func log_lines() -> Array[String]:
	var out: Array[String] = []
	for row in _res["log"]:
		var what: String
		if bool(row["replay"]):
			what = tx("l_replay")
		elif bool(row["ok"]):
			what = tx("l_ok")
		elif String(row["why"]) == M.X_SHORT:
			what = tx("l_no") % (M.text(M.X_SHORT, lang()) % (int(row["pay"]) - int(row["coins"])))
		else:
			what = tx("l_no") % reason(String(row["why"]))
		out.append(tx("r_log") % [String(row["req"]), tx("l_" + String(row["kind"])), what, names_of(row["given"]), str(int(row["coins"])),
			str(int(row["left"]))])
	return out


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % good_name(T.TARGET)
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_DEAL:
				parts.append(tx("g_deal"))
			T.G_LOST:
				parts.append(tx("g_lost") % good_name(T.TARGET))
			T.G_PAID:
				parts.append(tx("g_paid") % str(int(_res["pay"])))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_deal":
				out.append(tx(key) % [str(a[0]), str(a[1])])
			"h_lost":
				out.append(tx(key) % good_name(String(a[0])))
			"h_paid", "h_neg":
				out.append(tx(key) % str(a[0]))
			"h_haggle":
				out.append(tx(key) % [str(a[0]), str(a[1]), str(a[2])])
			"h_now":
				out.append(tx(key) % [str(a[0]), str(a[1]), str(a[2]), str(a[3])])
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


## A full-width key that trims a long line instead of widening the column (the full line stays as the tooltip)
func _wide(box: Node, text: String, cb: Callable) -> Button:
	var b := _key(text, cb)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.x = 1.0
	b.tooltip_text = text
	box.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	put_keys.clear()
	var c := T.cfg(trial)
	var dealt := bool(_res["dealt"])
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLE_KEYS:
		var at := k
		sample_keys[at] = _chip(sr, tx("s_" + at), at == String(trial["sample"]), func(): set_sample(at))
	var goods: PackedStringArray = []
	for k in T.KEYS:
		goods.append(tx("good") % [good_name(k), str(int(c["values"][k]))])
	_line_in(_list, tx("known") % [str(int(c["price"])), str(int(c["coins"])), str(int(c["left"])),
		("、" if lang() == "zh" else ", ").join(goods)], 15, INK)
	_line_in(_list, tx("g_scale"), 17, GOLD)
	var gb := UiTheme.vbox(4)
	gb.name = "Goods"
	_list.add_child(gb)
	var tray: Array = _res["tray"]
	for k in T.KEYS:
		var key := k
		var at := tray.find(key)
		var text := tx("k_off") % [good_name(key), str(at + 1)] if at >= 0 else tx("k_put") % [good_name(key), str(int(c["values"][key]))]
		var b := _wide(gb, text, func(): press_good(key))
		b.disabled = dealt
		put_keys[key] = b
	var hr := _flow(_list, "Scale")
	swap_key = _key(tx("k_swap"), swap)
	swap_key.disabled = dealt or tray.size() < 2
	hr.add_child(swap_key)
	haggle_key = _chip(hr, tx("c_haggle"), bool(_res["haggle_on"]), toggle_haggle)
	haggle_key.disabled = dealt
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var ar := _flow(_list, "Ask")
	var q: Dictionary = _res["quote"]
	var asking := not q.is_empty()
	ask_key = _key(tx("k_ask"), ask)
	ask_key.disabled = dealt or asking
	ar.add_child(ask_key)
	confirm_key = null
	cancel_key = null
	if asking:
		confirm_key = _key(tx("k_confirm"), confirm, true)
		confirm_key.disabled = bool(_res["stale"])
		cancel_key = _key(tx("k_cancel"), cancel)
		ar.add_child(confirm_key)
		ar.add_child(cancel_key)
	resend_key = null
	read_key = null
	new_key = null
	if not (_res["log"] as Array).is_empty():
		resend_key = _key(tx("k_resend"), resend)
		read_key = _key(tx("k_read"), read_back)
		ar.add_child(resend_key)
		ar.add_child(read_key)
		if dealt:
			new_key = _key(tx("k_new"), send_new)
			ar.add_child(new_key)
	if asking:
		var qp: Dictionary = q["plan"]
		_line_in(_list, tx("ask_stale") if bool(_res["stale"]) else tx("ask") % [str(int(qp["coins"])), str(int(qp["use"]))], 15, GOLD)
	var gr := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	gr.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % good_name(T.TARGET), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	_line_in(_right, original_line(), 15, DIM)
	_line_in(_right, tx("r_mine") % [str(int(_res["coins"])), str(int(_res["left"]))], 16, GOLD)
	if bool(_res["dealt"]):
		_line_in(_right, tx("r_receipt") % [String(_res["req"]), names_of(_res["given"]), str(int(_res["pay"]))], 16, INK)
		_line_in(_right, tx("r_fate") % fate_line(_res), 15, INK)
	else:
		for line in preview_lines():
			_line_in(_right, line, 15, INK)
	for line in log_lines():
		_line_in(_right, line, 15, DIM)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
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
