## P07-L2-16 the Vanish in the Fuss practice window: steal samples from E1, tidy back to the page, watch the rate move
## with the stolen cells and the load, pay a probe once, try 01S5 once an encounter, and pay a sample ransom with
## Negotiation and Haggle after a lost fight. Marked "practice only".
## Left: the encounter (face E1 / face it again, lose or win a sample fight), the sample steals (one key per item, take
## and tidy, a sample miss, drop), Vanish in the Fuss (the rate line, its details and the key, or why not), the cards
## and the scouting (the card, the probe 1/2/3, a blocked fight, load off, no valid capacity, heavier / lighter), the
## ransom scale (put on / take off, Negotiation, Haggle, haggle / cancel haggle, deal), the checks (the same request
## again, save, load, Wits refilled or emptied).
## Right: Wits and gold, the encounter, the stolen cells and the load, this encounter's try, what was stolen, the ransom
## scale's account, the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) closes the window. Nothing is saved outside the window.
## Opened by tools/p07/p07_escape_odds.gd and tests.
class_name P07EscapeOddsWindow
extends Window

const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const R := preload("res://core/run/faith/p07_escape_odds_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const HIST_MAX := 16

const TEXT := {
	"title": {"zh": "趁乱脱身与败后求饶（演练）", "en": "Vanish in the Fuss and the ransom (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 敌人、掉落、取样和估价都是样本", "en": "Practice only, no real run · enemy, loot, rolls and values are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_enc": {"zh": "接敌", "en": "Encounter"},
	"k_face": {"zh": "面对 E1", "en": "Face E1"},
	"k_again": {"zh": "再次挑战 E1", "en": "Face E1 again"},
	"k_lose": {"zh": "打输（样本）", "en": "Lose (sample)"},
	"k_win": {"zh": "打赢（样本）", "en": "Win (sample)"},
	"g_steal": {"zh": "偷取（样本，必中）", "en": "Steal (sample, always lands)"},
	"k_steal": {"zh": "偷到 %s", "en": "Steal %s"},
	"k_take": {"zh": "拿下并整理：%s", "en": "Take and tidy: %s"},
	"k_miss": {"zh": "偷取失手（样本）", "en": "Caught stealing (sample)"},
	"k_drop": {"zh": "丢掉 %s", "en": "Drop %s"},
	"g_chaos": {"zh": "趁乱脱身", "en": "Vanish in the Fuss"},
	"k_chaos": {"zh": "趁乱脱身（不耗次数）", "en": "Vanish in the Fuss (no Wits)"},
	"block_reason": {"zh": "开战受阻（样本）", "en": "fight blocked (sample)"},
	"g_cards": {"zh": "牌与侦察", "en": "Cards and scouting"},
	"k_card": {"zh": "持趁乱脱身", "en": "Hold Vanish in the Fuss"},
	"k_probe": {"zh": "探头 %d 点", "en": "Probe %d"},
	"k_block": {"zh": "开战受阻（样本）", "en": "Fight blocked (sample)"},
	"k_load": {"zh": "不算负重", "en": "Load off"},
	"k_cap": {"zh": "上限无效", "en": "No valid capacity"},
	"k_heavier": {"zh": "加重 %d（样本）", "en": "+%d load (sample)"},
	"k_lighter": {"zh": "减重 %d（样本）", "en": "−%d load (sample)"},
	"g_ransom": {"zh": "求饶天平", "en": "Ransom scale"},
	"k_put": {"zh": "放上 %s · 估价 %d", "en": "Put on %s · value %d"},
	"k_off": {"zh": "取下 %s", "en": "Take off %s"},
	"k_neg": {"zh": "谈判", "en": "Negotiation"},
	"k_haggle_card": {"zh": "讨个价", "en": "Haggle"},
	"k_haggle_on": {"zh": "讨个价", "en": "Haggle"},
	"k_haggle_off": {"zh": "取消讨价", "en": "Cancel haggle"},
	"k_deal": {"zh": "成交", "en": "Deal"},
	"g_check": {"zh": "重复与读档", "en": "Repeats and saves"},
	"k_same": {"zh": "同一请求再发", "en": "Same request again"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load_save": {"zh": "读档", "en": "Load"},
	"k_refill": {"zh": "次数补满（样本）", "en": "Refill Wits (sample)"},
	"k_zero": {"zh": "次数清零（样本）", "en": "Empty Wits (sample)"},
	"status": {"zh": "随机应变 %d · 金币 %d（样本）· 遭遇 %d · %s", "en": "Wits %d · gold %d (sample) · encounter %d · %s"},
	"stage_none": {"zh": "未接敌", "en": "no enemy"},
	"stage_page": {"zh": "战前", "en": "before the fight"},
	"stage_picking": {"zh": "选物中", "en": "picking"},
	"stage_forced": {"zh": "失手，只能开战", "en": "caught, fight only"},
	"stage_escaped": {"zh": "已脱身 · 敌人仍在", "en": "got away · the enemy is still here"},
	"stage_fight": {"zh": "开战", "en": "fighting"},
	"stage_ransom": {"zh": "求饶中", "en": "ransom"},
	"stage_paid": {"zh": "已求饶 · 敌人仍在", "en": "ransomed · the enemy is still here"},
	"stage_won": {"zh": "已打赢", "en": "won"},
	"g_now": {"zh": "这次遭遇", "en": "This encounter"},
	"cells_now": {"zh": "本次偷到 %d 格（每件只算一次，丢掉也算）", "en": "Cells stolen this time: %d (each once, dropped ones too)"},
	"load_now": {"zh": "负重 %d · 上限 %d", "en": "Load %d · capacity %d"},
	"g_try": {"zh": "这次的判定", "en": "This encounter's try"},
	"try_line": {"zh": "趁乱脱身 %d%% · 取样 %d（演练才看得到）· %s", "en": "Vanish in the Fuss %d%% · roll %d (practice only) · %s"},
	"g_bag": {"zh": "偷来的", "en": "Stolen"},
	"bag_line": {"zh": "遭遇 %d · %s · %d 格 · 重 %d%s", "en": "Encounter %d · %s · cells %d · weight %d%s"},
	"dropped": {"zh": "（已丢掉）", "en": " (dropped)"},
	"g_account": {"zh": "求饶账目", "en": "Ransom account"},
	"tray_line": {"zh": "托盘：%s", "en": "Tray: %s"},
	"tray_empty": {"zh": "托盘：空", "en": "Tray: empty"},
	"item_value": {"zh": "%s（估价 %d）", "en": "%s (value %d)"},
	"dealt": {"zh": "已成交：付 %d 金，用 %d 次随机应变", "en": "Deal done: %d gold, %d Wits used"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"m_ok": {"zh": "完成", "en": "Done"},
	"m_no": {"zh": "不行：%s", "en": "Not possible: %s"},
	"m_replay": {"zh": "同一请求，回原结果", "en": "Same request: the first result"},
	"m_saved": {"zh": "已存档（演练）", "en": "Saved (practice)"},
	"x_unfinished": {"zh": "手上的事还没完", "en": "Finish what is open first"},
	"x_won": {"zh": "已经打赢了", "en": "Already won"},
	"x_not_page": {"zh": "不在战前页", "en": "Not on the page before the fight"},
	"x_taken": {"zh": "这件已经偷过了", "en": "Already stolen"},
	"x_left": {"zh": "随机应变次数不够", "en": "Not enough Wits"},
	"x_not_picking": {"zh": "没有在选物", "en": "Nothing to pick"},
	"x_not_in_bag": {"zh": "包里没有这件", "en": "Not in the bag"},
	"x_no_foe": {"zh": "还没接敌", "en": "No enemy yet"},
	"x_nothing_sent": {"zh": "还没发过请求", "en": "Nothing sent yet"},
	"x_no_fight": {"zh": "没有在打", "en": "No fight going on"},
	"x_no_ransom": {"zh": "没有在求饶", "en": "No ransom going on"},
	"x_paid": {"zh": "这个敌人已付过探头，不重复收", "en": "The probe is already paid for this enemy"},
	"x_acted": {"zh": "已经对这个敌人动过手，不能补买探头", "en": "Already acted on this enemy: no probe now"},
	"x_nothing_saved": {"zh": "还没有存档", "en": "No save yet"},
	"h_face": {"zh": "接敌 #%d", "en": "Encounter #%d"},
	"h_steal": {"zh": "#%d 偷到 %s，余 %d", "en": "#%d stole %s, %d left"},
	"h_take": {"zh": "#%d 拿下 %s 并整理", "en": "#%d took %s and tidied"},
	"h_drop": {"zh": "丢掉 %s", "en": "dropped %s"},
	"h_miss": {"zh": "#%d 偷取失手，余 %d", "en": "#%d caught stealing, %d left"},
	"h_chaos": {"zh": "#%d 趁乱脱身 %d%%（取样 %d）：%s", "en": "#%d Vanish in the Fuss %d%% (roll %d): %s"},
	"h_lose": {"zh": "#%d 打输，开价 %d", "en": "#%d lost, asking %d"},
	"h_won": {"zh": "#%d 打赢", "en": "#%d won"},
	"h_on": {"zh": "放上 %s", "en": "put on %s"},
	"h_off": {"zh": "取下 %s", "en": "took off %s"},
	"h_deal": {"zh": "成交：付 %d 金，用 %d 次", "en": "deal: %d gold, %d Wits"},
	"h_toggle": {"zh": "切换：%s", "en": "toggled: %s"},
	"h_probe": {"zh": "付探头 %d 点", "en": "paid a probe of %d"},
	"h_refill": {"zh": "次数补满到 %d", "en": "Wits refilled to %d"},
	"h_zero": {"zh": "次数清零", "en": "Wits emptied"},
	"h_load": {"zh": "读档", "en": "loaded"},
	"got_away": {"zh": "脱身了", "en": "got away"},
	"not_away": {"zh": "没脱身", "en": "didn't get away"},
}

var practice: P07EscapeOddsPractice = null
var message := ""
var enc_keys: Dictionary = {}
var steal_keys: Dictionary = {}
var chaos_keys: Dictionary = {}
var card_keys: Dictionary = {}
var ransom_keys: Dictionary = {}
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


static func item_name(id: String) -> String:
	var d := R.item_def(id)
	return Names.of(d, UiText.lang) if d != null else id


static func key_name(k: String) -> String:
	var row := R.loot_row(k)
	if row.is_empty():
		row = R.tray_row(k)
		return item_name(String(row.get("id", k))) if not row.is_empty() else k
	return "%s #%d" % [item_name(String(row["id"])), int(row["uid"])]


func why_text(why: String) -> String:
	if TEXT.has("x_" + why):
		return tx("x_" + why)
	if why == T.X_BLOCK:
		return T.text(T.X_BLOCK, lang()) % tx("block_reason")
	if why == M.X_DONE:
		return M.text(why, lang())
	if why.begins_with(R.HAGGLE_WHY):
		return M.text(why.trim_prefix(R.HAGGLE_WHY), lang())
	return T.text(why, lang())


static func open(host: Node) -> P07EscapeOddsWindow:
	if host == null:
		return null
	var w := P07EscapeOddsWindow.new()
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


func _did(step: Dictionary) -> Dictionary:
	message = _result_text(step)
	_refresh()
	return step


func _result_text(step: Dictionary) -> String:
	var res: Dictionary = step.get("res", {})
	if bool(res.get("replay", false)):
		return tx("m_replay")
	if not bool(step.get("ok", false)):
		var why := String(step.get("why", ""))
		if why == M.X_SHORT:
			return tx("m_no") % (M.text(M.X_SHORT, lang()) % (int(res.get("coins", 0)) - practice.coins))
		return tx("m_no") % why_text(why)
	if res.has("roll"):
		return T.text("roll", lang()) % [int(res["pct"]), T.text(String(res["go"]), lang())]
	if res.has("given"):
		return tx("dealt") % [int(res["coins"]), int(res["use"])]
	return tx("m_ok")


func face() -> Dictionary:
	return _did(practice.face())


func steal(key: String) -> Dictionary:
	return _did(practice.steal(key))


func take() -> Dictionary:
	return _did(practice.take())


func drop(key: String) -> Dictionary:
	return _did(practice.drop(key))


func miss() -> Dictionary:
	return _did(practice.miss())


func chaos() -> Dictionary:
	return _did(practice.chaos())


func resend_same() -> Dictionary:
	return _did(practice.resend_same())


func lose() -> Dictionary:
	return _did(practice.lose())


func win() -> Dictionary:
	return _did(practice.win())


func put(key: String) -> Dictionary:
	return _did(practice.put(key))


func haggle_on() -> Dictionary:
	return _did(practice.toggle_haggle_on())


func deal() -> Dictionary:
	return _did(practice.deal())


func toggle(what: String) -> Dictionary:
	return _did(practice.toggle(what))


func probe(points: int) -> Dictionary:
	return _did(practice.pay_probe(points))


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
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func status_lines() -> Array[String]:
	var res: Array[String] = []
	res.append(tx("status") % [practice.left, practice.coins, practice.enc_no, tx("stage_" + practice.stage)])
	return res


## Vanish in the Fuss on the page: the rate line (an estimate while picking) and its details, or why it can't be tried
func chaos_lines() -> Array[String]:
	var res: Array[String] = []
	if not practice.card or not practice.stage in ["page", "picking", "forced"]:
		return res
	var why := T.why_not(practice.try_state, practice.ctx())
	if why == T.X_BUSY:
		why = T.X_OK     # while picking the page shows the estimate; the key itself waits for the tidy
	if why != T.X_OK:
		res.append(why_text(why))
		return res
	var od := practice.odds_now()
	res.append(O.line(od, practice.rules(), lang()))
	res.append(O.detail(od, practice.rules(), lang()))
	return res


func now_lines() -> Array[String]:
	var res: Array[String] = []
	if practice.enc_no == 0:
		return res
	res.append(tx("cells_now") % practice.cells_now())
	res.append(tx("load_now") % [practice.weight(), R.CAP if practice.cap_valid else 0])
	return res


func try_lines() -> Array[String]:
	var res: Array[String] = []
	var rec := T.try_of(practice.try_state, practice.enc_no)
	if rec.is_empty():
		return res
	res.append(tx("try_line") % [int(rec["pct"]), int(rec["roll"]), T.text(String(rec["go"]), lang())])
	return res


func bag_lines() -> Array[String]:
	var res: Array[String] = []
	for raw in practice.taken:
		var row := raw as Dictionary
		var k := String(row["key"])
		res.append(tx("bag_line") % [int(row["enc"]), key_name(k), int(row["cells"]), int(row["weight"]), "" if k in practice.bag else tx("dropped")])
	return res


func account_lines() -> Array[String]:
	var res: Array[String] = []
	if not practice.stage in ["ransom", "paid"]:
		return res
	var p := practice.plan_now()
	res.append(M.text("price", lang()) % int(p["price"]))
	var names := PackedStringArray()
	for row in practice.tray_rows():
		names.append(tx("item_value") % [key_name(String(row["key"])), int(row["value"])])
	res.append(tx("tray_line") % ("、" if lang() == "zh" else ", ").join(names) if not names.is_empty() else tx("tray_empty"))
	if int(p["neg_extra"]) > 0:
		res.append(M.text("neg", lang()) % [key_name(String(p["top_key"])), int(p["neg_extra"])])
	if bool(practice.cards["haggle"]):
		res.append(M.haggle_line(p, lang()))
	res.append(M.text("pay", lang()) % int(p["coins"]))
	if int(p["waste"]) > 0:
		res.append(M.text("waste", lang()) % int(p["waste"]))
	return res


## A toggle in the history, by its key's name (the ransom cards by theirs)
static func toggle_name(what: String) -> String:
	match what:
		"neg":
			return tx("k_neg")
		"haggle":
			return tx("k_haggle_card")
		"load_save":
			return tx("k_load_save")
		"heavier", "lighter":
			return tx("k_" + what) % R.WEIGHT_STEP
	return tx("k_" + what) if TEXT.has("k_" + what) else what


func hist_line(h: Array) -> String:
	var tag := String(h[0])
	match tag:
		"face":
			return tx("h_face") % int(h[1])
		"steal":
			return tx("h_steal") % [int(h[1]), key_name(String(h[2])), int(h[3])]
		"take":
			return tx("h_take") % [int(h[1]), key_name(String(h[2]))]
		"drop":
			return tx("h_drop") % key_name(String(h[1]))
		"miss":
			return tx("h_miss") % [int(h[1]), int(h[2])]
		"chaos":
			return tx("h_chaos") % [int(h[1]), int(h[2]), int(h[3]), tx("got_away") if bool(h[4]) else tx("not_away")]
		"lose":
			return tx("h_lose") % [int(h[1]), int(h[2])]
		"won":
			return tx("h_won") % int(h[1])
		"on", "off":
			return tx("h_" + tag) % key_name(String(h[1]))
		"deal":
			return tx("h_deal") % [int(h[1]), int(h[2])]
		"toggle":
			return tx("h_toggle") % toggle_name(String(h[1]))
		"probe":
			return tx("h_probe") % int(h[1])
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
	return [["e", enc_keys], ["s", steal_keys], ["x", chaos_keys], ["c", card_keys], ["r", ransom_keys], ["k", check_keys]]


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
	var st := practice.stage
	enc_keys["face"] = _chip(f, tx("k_face") if practice.enc_no == 0 else tx("k_again"), face, not st in ["none", "escaped", "paid"])
	if st in ["fight", "forced"]:
		enc_keys["lose"] = _chip(f, tx("k_lose"), lose)
		enc_keys["win"] = _chip(f, tx("k_win"), win)


func _steal_group() -> void:
	var st := practice.stage
	if not st in ["page", "picking", "forced"]:
		return
	_line_in(_list, tx("g_steal"), 17, GOLD)
	var f := _flow(_list, "Steal")
	if st == "picking":
		steal_keys["take"] = _chip(f, tx("k_take") % key_name(String(practice.candidate["key"])), take)
		_reveal_at = f
		return
	if st == "page":
		for k in R.loot_keys():
			if not k in practice.taken_keys():
				steal_keys[k] = _chip(f, tx("k_steal") % key_name(k), steal.bind(k), practice.left < 1)
		steal_keys["miss"] = _chip(f, tx("k_miss"), miss, practice.left < 1)
	for k in practice.bag:
		steal_keys["drop:" + String(k)] = _chip(f, tx("k_drop") % key_name(String(k)), drop.bind(String(k)))


func _chaos_group() -> void:
	if not practice.card or not practice.stage in ["page", "picking", "forced"]:
		return
	_line_in(_list, tx("g_chaos"), 17, GOLD)
	var lines := chaos_lines()
	for i in lines.size():
		_line_in(_list, lines[i], 15 if i == 0 else 13, INK if i == 0 else DIM)
	var f := _flow(_list, "Chaos")
	chaos_keys["chaos"] = _chip(f, tx("k_chaos"), chaos, T.why_not(practice.try_state, practice.ctx()) != T.X_OK)


func _card_group() -> void:
	_line_in(_list, tx("g_cards"), 17, GOLD)
	var f := _flow(_list, "Cards")
	card_keys["card"] = _chip(f, tx("k_card"), toggle.bind("card"), false, practice.card)
	var probe_why := practice.can_probe()
	for n in [1, 2, 3]:
		card_keys["probe%d" % n] = _chip(f, tx("k_probe") % n, probe.bind(n), probe_why != "", practice.probe == n)
	card_keys["block"] = _chip(f, tx("k_block"), toggle.bind("block"), false, practice.fight_block)
	card_keys["load"] = _chip(f, tx("k_load"), toggle.bind("load"), false, not practice.load_on)
	card_keys["cap"] = _chip(f, tx("k_cap"), toggle.bind("cap"), false, not practice.cap_valid)
	card_keys["heavier"] = _chip(f, tx("k_heavier") % R.WEIGHT_STEP, toggle.bind("heavier"))
	card_keys["lighter"] = _chip(f, tx("k_lighter") % R.WEIGHT_STEP, toggle.bind("lighter"), practice.extra_weight <= 0)


func _ransom_group() -> void:
	if practice.stage != "ransom":
		return
	_line_in(_list, tx("g_ransom"), 17, GOLD)
	var f := _flow(_list, "Ransom")
	for row in R.TRAY:
		var k := String(row[1])
		var label := tx("k_off") % key_name(k) if k in practice.tray else tx("k_put") % [key_name(k), int(row[2])]
		ransom_keys[k] = _chip(f, label, put.bind(k), false, k in practice.tray)
	ransom_keys["neg"] = _chip(f, tx("k_neg"), toggle.bind("neg"), false, bool(practice.cards["neg"]))
	ransom_keys["haggle_card"] = _chip(f, tx("k_haggle_card"), toggle.bind("haggle"), false, bool(practice.cards["haggle"]))
	if bool(practice.cards["haggle"]):
		var why := String(practice.plan_now()["haggle_why"]) if not practice.haggle_on else M.H_OK
		ransom_keys["haggle"] = _chip(f, tx("k_haggle_off") if practice.haggle_on else tx("k_haggle_on"), haggle_on, why != M.H_OK, practice.haggle_on)
	ransom_keys["deal"] = _chip(f, tx("k_deal"), deal)
	var p := practice.plan_now()
	if bool(practice.cards["haggle"]):
		_line_in(_list, M.haggle_line(p, lang()), 13, DIM)
	_line_in(_list, M.text("pay", lang()) % int(p["coins"]), 15, INK if bool(p["ok"]) else WARN)
	_reveal_at = f


func _check_group() -> void:
	_line_in(_list, tx("g_check"), 17, GOLD)
	var f := _flow(_list, "Check")
	check_keys["same"] = _chip(f, tx("k_same"), resend_same, practice.last_q.is_empty())
	check_keys["save"] = _chip(f, tx("k_save"), save_now)
	check_keys["load"] = _chip(f, tx("k_load_save"), load_now, practice.saved == "")
	check_keys["refill"] = _chip(f, tx("k_refill"), refill)
	check_keys["zero"] = _chip(f, tx("k_zero"), zero)


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	_reveal_at = null
	_enc_group()
	_steal_group()
	_chaos_group()
	_ransom_group()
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
	_section("g_now", now_lines(), 13, INK)
	_section("g_try", try_lines(), 13, INK)
	_section("g_bag", bag_lines(), 13, INK)
	_section("g_account", account_lines(), 13, INK)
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
