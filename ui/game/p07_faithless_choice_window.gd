## P07-1T practice window: the faithless Andreus at his normal qual slots. Marked "practice only, numbers for the
## practice". Left: the run (character, explicit faithless or why not, level, the pick on show, cards taken and slots
## spent), the eight character cards in two groups (passives, event cards: open / rules only / taken / hidden, with
## the reason) and the slot's real generic fallback cards. Clicking a card shows what it gives now and when it is next
## usable, with [Take it] / [Cancel] (cancelling spends nothing). Right: one ransom on the practice copy (a constructed
## lost fight, the real offer): the original price, the four ways to pay it (no card, Negotiation only, Haggle only,
## both: the higher discount), this time's price, [Haggle] on / off, [Pay] / [Refuse]; then what changed. Keys: [Next
## qual slot], [A ransom], [Save and load], [Next chapter], [Start over], [Back]. Closing drops everything. Opened by
## tools/p07/p07_faithless_choice.gd and tests only.
class_name P07FaithlessChoiceWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const SHOWN := 6
## QA-Faithless-Choice: room kept around a key row scrolled into view (the Haggle / Pay / Refuse row on the right, the
## named preview with Take it / Cancel on the left), and for how many frames after a refresh it is brought into view
## (the wrapped lines and the scroll bar settle over a few frames)
const KEYS_PAD := 6.0
const KEYS_FRAMES := 6

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 无信者的专属质变牌（演练）", "en": "Andreus · faithless character cards (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 数值只供演练", "en": "Practice only, does not affect a real run · numbers for the practice only"},
	# cards
	"c_01P1": {"zh": "先手准备", "en": "Head Start"},
	"c_01P2": {"zh": "谈判", "en": "Negotiation"},
	"c_01P3": {"zh": "藏身", "en": "Hiding Place"},
	"c_01P4": {"zh": "暗记", "en": "Marked Ground"},
	"c_01S1": {"zh": "抢先一步", "en": "Strike First"},
	"c_01S2": {"zh": "讨个价", "en": "Haggle"},
	"c_01S3": {"zh": "探头", "en": "Peek"},
	"c_01S4": {"zh": "假退", "en": "Feint"},
	"r_01P1": {"zh": "每战开场到第一次实际掉血前，前 3 次自主武器命中依次额外造成 3、6、9 直接伤害",
		"en": "Each fight, until you first lose Health, your first 3 own weapon hits deal +3, +6, +9 direct damage"},
	"r_01P2": {"zh": "每次求饶，托盘上原估价最高的一件合法普通实物按 1.5 倍抵价；多抵的部分最多为原总报价的 25%。不改售价，不找零",
		"en": "On every ransom, the tray item of the highest value counts 1.5 times; the extra is at most 25% of the original total. Sale prices stay; no change"},
	"r_01P3": {"zh": "开战时同一只包里有一块连续 2×2 空格：第一次将直接扣血的敌方命中最多抵消 18 点",
		"en": "If one bag has a free 2x2 block when a fight starts, the first enemy hit that would cost Health loses up to 18"},
	"r_01P4": {"zh": "首次走到不同的非战普通点时，给相邻、已知、未访问且可偷袭的普通战点留记号；偷袭时每个记号多削对手生命上限的 5%",
		"en": "Reaching a new non-combat place marks the known, unvisited normal fights next to it; each mark adds 5% of the foe's max Health to an ambush"},
	"r_01S1": {"zh": "合法偷袭确认前：基础削血从 30% 降到 20%，换一件定时武器首次出手提前 1.5 秒",
		"en": "Before an ambush: cut the base 30% to 20% to make one timed weapon's first own strike 1.5 s earlier"},
	"r_01S2": {"zh": "求饶天平打开时：可交出 1 次剩余偷袭，抵原总报价的 40%。成交才扣；不足、撤回或拒绝不扣",
		"en": "When the ransom scale opens: give up one ambush use left to cover 40% of the original total. Spent only on a deal; not when short, withdrawn or refused"},
	"r_01S3": {"zh": "有已知对手的普通战前：花 1 点地图时间，按当前摆法试演开场 4 秒，只看首次出手、缺耐和掉血的先后",
		"en": "Before a normal fight with a known foe: spend 1 map time to try the first 4 s with the bag as it is; only who strikes, tires and bleeds first"},
	"r_01S4": {"zh": "普通战前：放弃本场偷袭，让一件定时武器等敌方首次直接攻击后再出手，命中额外 +12，来袭没掉血则 +20",
		"en": "Before a normal fight: give up the ambush; one timed weapon waits for the foe's first direct attack, then +12 on a hit, +20 if that attack cost no Health"},
	# left column
	"f_char": {"zh": "角色：%s · 第 %d 级 · 第 %d 章", "en": "Character: %s · level %d · chapter %d"},
	"f_ok": {"zh": "无信：明确选择了不奉神（演练给定）", "en": "Faithless: chose no god (given by the practice)"},
	"f_has_faith": {"zh": "奉着神：没有专属质变牌，质变位照原样", "en": "Follows a god: no character cards, qual slots as usual"},
	"f_lapsed": {"zh": "奉的神暂时失效：不算无信，质变位照原样", "en": "The god is out of effect for now: not faithless, qual slots as usual"},
	"f_undeclared": {"zh": "还没有明确选择无信：质变位照原样", "en": "No explicit faithless choice yet: qual slots as usual"},
	"f_tutorial": {"zh": "教程章：质变位照原样", "en": "Tutorial chapter: qual slots as usual"},
	"f_other_character": {"zh": "这位角色没有这组专属牌", "en": "This character has none of these cards"},
	"f_suspended": {"zh": "暂停中（构造的改信对照）：专属牌不生效、不计数", "en": "Paused (constructed faith switch): the cards do nothing and count nothing"},
	"f_taken": {"zh": "已选专属 %d / %d：%s", "en": "Character cards %d / %d: %s"},
	"f_slots": {"zh": "已用质变位：%s", "en": "Qual slots spent: %s"},
	"f_slot_row": {"zh": "%d 级 %s", "en": "level %d %s"},
	"f_none": {"zh": "无", "en": "none"},
	"f_skipped": {"zh": "跳过", "en": "skipped"},
	"p_slot": {"zh": "第 %d 级质变位：选一张专属牌，或照原样选一张通用牌（只占这一位）", "en": "Level %d qual slot: one character card, or a generic card as usual (this slot only)"},
	"p_slot_closed": {"zh": "第 %d 级质变位：%s，只能选通用牌", "en": "Level %d qual slot: %s; generic cards only"},
	"p_full": {"zh": "专属牌已经选满", "en": "character cards are full"},
	"p_all_taken": {"zh": "能演练的专属牌都选过了", "en": "every card this practice settles is taken"},
	"p_normal": {"zh": "第 %d 级普通选牌：照原样", "en": "Level %d normal pick: as usual"},
	"p_opening": {"zh": "开局质变位：照原样，不给专属牌", "en": "Opening qual slot: as usual, no character cards"},
	"p_extra": {"zh": "额外的选牌：照原样，不给专属牌", "en": "An extra pick: as usual, no character cards"},
	"p_none": {"zh": "现在不欠选牌：点【下一个质变位】", "en": "No pick owed: press Next qual slot"},
	"g_passive": {"zh": "局内永久被动", "en": "Passives for the rest of the trip"},
	"g_special": {"zh": "事件特殊牌（每个合格事件可用一次）", "en": "Event cards (once per eligible event)"},
	"g_generic": {"zh": "通用牌（原样）", "en": "Generic cards (as usual)"},
	"s_rules": {"zh": "仅看规则：效果没有接进演练，不能选", "en": "Rules only: not wired into the practice, cannot be chosen"},
	"s_taken": {"zh": "已选", "en": "taken"},
	"s_closed": {"zh": "这一位不给专属牌", "en": "not on this slot"},
	"s_no_ambush": {"zh": "（现在偷袭次数用完了）", "en": "(no ambush left right now)"},
	"v_head": {"zh": "选%s", "en": "Take %s"},
	"v_now_neg": {"zh": "现在：不用花什么，从下一次求饶起每次自动生效", "en": "Now: nothing to spend; it works by itself from the next ransom on"},
	"v_next_neg": {"zh": "下次：托盘上最贵的一件按 1.5 倍抵价，多抵的最多为原总报价的 25%；托盘空着就不起作用", "en": "Next: the dearest tray item counts 1.5 times, the extra at most 25% of the total; nothing on an empty tray"},
	"v_now_haggle": {"zh": "现在：偷袭还剩 %d 次", "en": "Now: %d ambush uses left"},
	"v_next_haggle": {"zh": "下次：求饶时可交 1 次偷袭抵原总报价的 40%，成交才扣", "en": "Next: on a ransom, give one ambush use for 40% of the total, spent only on a deal"},
	"v_generic": {"zh": "通用牌，照原样生效", "en": "A generic card, as usual"},
	"v_cost": {"zh": "只占这一个质变位；同级普通牌照拿；没选的专属牌以后还能选", "en": "Spends this qual slot only; normal picks as usual; untaken cards stay for later"},
	# right column
	"e_none": {"zh": "还没有求饶：点【来一次求饶】在演练里输一场普通战（构造），开价按真实规则", "en": "No ransom yet: A ransom loses a normal fight in the practice (constructed); the price follows the real rules"},
	"e_head": {"zh": "求饶（构造的败仗）：原总报价 %d 金", "en": "Ransom (a constructed lost fight): %d coins asked in all"},
	"e_merged": {"zh": "（%d 笔合并）", "en": " (%d losses together)"},
	"e_purse": {"zh": "钱包 %d 金 · 偷袭还剩 %d 次", "en": "Purse %d coins · %d ambush uses left"},
	"e_tray": {"zh": "托盘：点包里的一件放上去，再点拿回来", "en": "Tray: click a bag item to put it on, again to take it back"},
	"e_tray_none": {"zh": "包里没有能放上托盘的东西", "en": "Nothing in the bag can go on the tray"},
	"e_item": {"zh": "%s %d", "en": "%s %d"},
	"e_way": {"zh": "%s：补 %d 金", "en": "%s: %d coins to add"},
	"w_none": {"zh": "不用牌", "en": "No card"},
	"w_neg": {"zh": "只有谈判", "en": "Negotiation only"},
	"w_haggle": {"zh": "只有讨个价", "en": "Haggle only"},
	"w_both": {"zh": "两张都用", "en": "Both"},
	"e_now": {"zh": "这一次：托盘 %d + 谈判多抵 %d + 讨个价抵 %d，补 %d 金", "en": "This time: tray %d + Negotiation %d + Haggle %d, %d coins to add"},
	"e_over": {"zh": "多出 %d，不找零", "en": "%d over, no change"},
	"e_neg_item": {"zh": "谈判按 1.5 倍算的是【%s】", "en": "Negotiation counts %s 1.5 times"},
	"e_neg_cap": {"zh": "（到了 25% 的上限）", "en": " (at the 25% cap)"},
	"e_haggle_on": {"zh": "讨个价：这一次要用（成交才扣 1 次偷袭）", "en": "Haggle: on for this one (one ambush use, only on a deal)"},
	"e_haggle_off": {"zh": "讨个价：这一次没用", "en": "Haggle: not used on this one"},
	"h_not_held": {"zh": "讨个价：没有这张牌", "en": "Haggle: not taken"},
	"h_used": {"zh": "讨个价：这一场已经用过", "en": "Haggle: used on this one already"},
	"h_free": {"zh": "讨个价：免单，不能用", "en": "Haggle: free, not usable"},
	"h_core": {"zh": "讨个价：核心处不能用", "en": "Haggle: not at the core"},
	"h_paused": {"zh": "讨个价：暂停中", "en": "Haggle: paused"},
	"h_no_ambush": {"zh": "讨个价：偷袭次数用完了", "en": "Haggle: no ambush use left"},
	# QA-Faithless-Choice: wording as ruled (acceptance #1530)
	"h_covered": {"zh": "已抵足，无需讨价", "en": "Already covered."},
	"h_no_saving": {"zh": "这次讨价省不了钱", "en": "No savings on this offer."},
	"e_haggle_save": {"zh": "用 1 次偷袭，少付 %d 金", "en": "Use 1 ambush to save %d gold."},
	"e_next": {"zh": "成交以后：钱包 %d 金，偷袭还剩 %d 次", "en": "After the deal: purse %d coins, %d ambush uses left"},
	"l_paid": {"zh": "成交：交出 %d 件、补 %d 金（原总报价 %d）%s", "en": "Deal: %d items and %d coins (asked %d)%s"},
	"u_neg": {"zh": "，谈判多抵 %d", "en": ", Negotiation +%d"},
	"u_haggle": {"zh": "，讨个价抵 %d", "en": ", Haggle %d"},
	"l_refused": {"zh": "不求饶：托盘上的东西回包里，照原样扣体力", "en": "Refused: the tray goes back to the bag, Vitality lost as usual"},
	"l_took": {"zh": "%d 级质变位选了%s", "en": "Level %d qual slot: took %s"},
	"l_auto": {"zh": "一路照原样拿了 %d 张（普通牌、开局质变位）", "en": "Took %d cards on the way as usual (normal picks, opening slot)"},
	# keys
	"k_advance": {"zh": "下一个质变位", "en": "Next qual slot"},
	"k_event": {"zh": "来一次求饶", "en": "A ransom"},
	"k_reload": {"zh": "存档再读", "en": "Save and load"},
	"k_chapter": {"zh": "下一章", "en": "Next chapter"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"k_take": {"zh": "就选它", "en": "Take it"},
	"k_cancel": {"zh": "取消", "en": "Cancel"},
	"k_haggle": {"zh": "讨个价", "en": "Haggle"},
	"k_pay": {"zh": "付钱", "en": "Pay"},
	"k_refuse": {"zh": "不求饶", "en": "Refuse"},
	# one-line answers
	"x_on_slot": {"zh": "先在这一位上选一张", "en": "Choose on this slot first"},
	"x_last_slot": {"zh": "后面没有质变位了", "en": "No qual slot left"},
	"x_event_open": {"zh": "求饶还在等你答复", "en": "A ransom is still waiting"},
	"x_short": {"zh": "钱不够", "en": "Not enough coins"},
	"x_no_offer": {"zh": "这一场开不出价", "en": "No price on this fight"},
	"x_reloaded": {"zh": "存档再读：选过的牌、用过的位和求饶记录都还在", "en": "Saved and loaded: cards, spent slots and ransoms are all still there"},
	"x_chapter": {"zh": "进了下一章：选过的牌和用过的位都还在，不会再发一次", "en": "Next chapter: cards and spent slots stay, nothing is offered again"},
	"x_bad_save": {"zh": "存档读不回来，没有变化", "en": "The save could not be read back; nothing changed"},
}

var plan: P07FaithlessChoice = null
## Character card keys by id (open ones) and the generic keys in order
var card_keys: Dictionary = {}
var generic_keys: Array[Button] = []
## Bag items as tray keys while a ransom is open: {uid: Button}
var tray_keys: Dictionary = {}
var take_key: Button = null
var cancel_key: Button = null
var haggle_key: Button = null
var pay_key: Button = null
var refuse_key: Button = null
var advance_key: Button = null
var event_key: Button = null
var reload_key: Button = null
var chapter_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
## The card shown with its preview ("" = none; a generic card is "g<i>")
var selected := ""
var flash := ""
var log_lines: Array[String] = []
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _keys_frames := 0
## QA-Faithless-Choice: what the card list does after the next refresh ("confirm": show the named preview with Take it /
## Cancel; "back": return to where it stood when the card was clicked), what it does over the settle frames, and that spot
var _list_mode := ""
var _list_goal := ""
var _list_back := 0
var _confirm_head: Label = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] over [param sample] (read only); [param declared] = the explicit faithless choice
static func open(host: Node, sample: RunState, declared: bool = true) -> P07FaithlessChoiceWindow:
	if host == null or sample == null:
		return null
	var w := P07FaithlessChoiceWindow.new()
	w.plan = P07FaithlessChoice.new(sample, declared)
	w.plan.start()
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
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Slot", LIST_RECT)
	_right = _column(bg, "Ransom", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	advance_key = UiTheme.make_stone_button(tx("k_advance"), advance)
	event_key = UiTheme.make_stone_button(tx("k_event"), open_event)
	reload_key = UiTheme.make_stone_button(tx("k_reload"), save_and_load)
	chapter_key = UiTheme.make_stone_button(tx("k_chapter"), next_chapter)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [advance_key, event_key, reload_key, chapter_key, restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	if is_inside_tree():
		get_tree().process_frame.connect(_settle_frame)     # QA-Faithless-Choice (a signal, so windows built on this one keep their own _process)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true     # QA-Faithless-Choice: a key reached by Tab scrolls into view
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
## Click a card: show what it gives ([param id] = a card id, or "g<i>" for generic card i)
func select(id: String) -> void:
	if _closed:
		return
	_list_back = (_list.get_parent() as ScrollContainer).scroll_vertical     # QA-Faithless-Choice: where Cancel returns to
	_list_mode = "confirm"
	selected = id
	flash = ""
	_refresh()


func cancel() -> void:
	selected = ""
	_list_mode = "back" if _list != null else ""
	_refresh()


## [Take it]: the selected card on this slot
func take() -> Dictionary:
	if _closed or selected == "":
		return {}
	var lvl := int(plan.slot_now()["level"])
	var got: Dictionary
	if selected.begins_with("g"):
		got = plan.take_generic(int(selected.substr(1)))
		if String(got["reason"]) == "":
			log_lines.push_front(tx("l_took") % [lvl, card_name(String(got["id"]))])
	else:
		got = plan.take_card(selected)
		if String(got["reason"]) == "":
			log_lines.push_front(tx("l_took") % [lvl, card_name(selected)])
	selected = ""
	flash = ""
	_refresh()
	return got


func advance() -> Dictionary:
	if _closed:
		return {}
	var got := plan.advance()
	selected = ""
	flash = _answer(String(got["reason"]))
	if not (got["auto"] as Array).is_empty():
		log_lines.push_front(tx("l_auto") % (got["auto"] as Array).size())
	_refresh()
	return got


func open_event() -> Dictionary:
	if _closed:
		return {}
	var got := plan.open_event()
	flash = _answer(String(got["reason"]))
	_refresh()
	return got


func toggle_haggle() -> String:
	if _closed:
		return ""
	var why := plan.set_haggle(not plan.haggle_on)
	_refresh()
	return why


## Put a bag item on the tray or take it back
func toggle_tray(uid: int) -> String:
	if _closed:
		return ""
	var why := ""
	if plan.tray.has(uid):
		plan.take_back(uid)
	else:
		why = plan.put(uid)
	_refresh()
	return why


func pay() -> Dictionary:
	if _closed:
		return {}
	var got := plan.pay()
	if String(got["reason"]) == "":
		var q: Dictionary = got["quote"]
		log_lines.push_front(tx("l_paid") % [int(got["given"]), int(q["due"]), int(q["price"]), _used(q)])
		flash = ""
	else:
		flash = _answer(String(got["reason"]))
	_refresh()
	return got


func refuse() -> Dictionary:
	if _closed:
		return {}
	var got := plan.refuse()
	if String(got["reason"]) == "":
		log_lines.push_front(tx("l_refused"))
	_refresh()
	return got


func save_and_load() -> Dictionary:
	if _closed or plan.run == null:
		return {}
	var got := plan.load_save(plan.save())
	flash = tx("x_reloaded") if String(got["reason"]) == "" else tx("x_bad_save")
	_refresh()
	return got


func next_chapter() -> Dictionary:
	if _closed:
		return {}
	var got := plan.change_chapter()
	flash = tx("x_chapter") if String(got["reason"]) == "" else _answer(String(got["reason"]))
	_refresh()
	return got


func restart() -> void:
	if _closed:
		return
	plan.start()
	selected = ""
	flash = ""
	log_lines.clear()
	_refresh()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if plan != null:
		plan.close()
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed


func _answer(reason: String) -> String:
	return tx("x_" + reason) if reason != "" and TEXT.has("x_" + reason) else ""
#endregion


#region texts
func card_name(cid: String) -> String:
	if TEXT.has("c_" + cid):
		return "【%s】" % tx("c_" + cid)
	var lv := plan.practice_level() if plan != null else null
	if lv != null and lv.card_def(StringName(cid)) != null:
		return "【%s】" % Names.of(lv.card_def(StringName(cid)))
	return cid


func generic_effect(cid: String) -> String:
	var lv := plan.practice_level()
	return lv.card_text(StringName(cid)) if lv != null else ""


func _used(q: Dictionary) -> String:
	var out := ""
	if int(q.get("neg_extra", 0)) > 0:
		out += tx("u_neg") % int(q["neg_extra"])
	if int(q.get("haggle_off", 0)) > 0:
		out += tx("u_haggle") % int(q["haggle_off"])
	return out


## A bag item's name
func item_name(uid: int) -> String:
	var inst := plan.run.board.get_item(uid) if plan.run != null else null
	return "【%s】" % Names.of(inst.def) if inst != null else ""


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


## What the left column says about the run
func facts() -> Array[String]:
	var lines: Array[String] = []
	if plan.run == null:
		return lines
	var r := plan.run
	lines.append(tx("f_char") % [Names.of(r.character) if r.character != null else String(r.character_id), plan.practice_level().level(), plan.record.chapter])
	var why := plan.faithless()
	lines.append(tx("f_ok") if why == "" else tx("f_" + why))
	var names: Array[String] = []
	for cid in plan.record.chosen:
		names.append(card_name(cid))
	lines.append(tx("f_taken") % [plan.record.chosen.size(), P07FaithlessChoice.MAX_CARDS, "、".join(names) if not names.is_empty() else tx("f_none")])
	var spent: Array[String] = []
	for s in plan.record.slots:
		spent.append(tx("f_slot_row") % [int(s["level"]), card_name(String(s["took"])) if String(s["took"]) != "" else tx("f_skipped")])
	lines.append(tx("f_slots") % ("；".join(spent) if not spent.is_empty() else tx("f_none")))
	return lines


func slot_line() -> String:
	var st := plan.slot_now()
	match String(st["kind"]):
		P07FaithlessChoice.K_SLOT:
			if bool(st["open"]):
				return tx("p_slot") % int(st["level"])
			var why := String(st["reason"])
			var what := tx("p_" + why) if TEXT.has("p_" + why) else tx("f_" + why)
			return tx("p_slot_closed") % [int(st["level"]), what]
		P07FaithlessChoice.K_NORMAL:
			return tx("p_normal") % int(st["level"])
		P07FaithlessChoice.K_OPENING:
			return tx("p_opening")
		P07FaithlessChoice.K_EXTRA:
			return tx("p_extra")
	return tx("p_none")


## The preview of the selected card: [head, now, next, cost]
func preview_lines() -> Array[String]:
	var lines: Array[String] = []
	if selected == "":
		return lines
	if selected.begins_with("g"):
		var ids := plan.generic_ids()
		var i := int(selected.substr(1))
		var cid := ids[i] if i >= 0 and i < ids.size() else ""
		lines.append(tx("v_head") % card_name(cid))
		lines.append(tx("v_generic") + (("：" if UiText.lang == "zh" else ": ") + generic_effect(cid) if generic_effect(cid) != "" else ""))
	else:
		var pv := plan.preview(selected)
		lines.append(tx("v_head") % card_name(selected))
		if selected == P07FaithlessChoice.NEG:
			lines.append(tx("v_now_neg"))
			lines.append(tx("v_next_neg"))
		else:
			lines.append(tx("v_now_haggle") % int(pv["ambush"]) + (tx("s_no_ambush") if String(pv["why"]) != "" else ""))
			lines.append(tx("v_next_haggle"))
	lines.append(tx("v_cost"))
	return lines


## The balance: the head, purse and ambush (the tray keys go after these)
func ransom_head() -> Array[String]:
	var lines: Array[String] = []
	if plan.event.is_empty():
		lines.append(tx("e_none"))
		return lines
	var parts := int(plan.event.get("parts", 1))
	lines.append(tx("e_head") % int(plan.event["base"]) + (tx("e_merged") % parts if parts > 1 else ""))
	lines.append(tx("e_purse") % [plan.run.wallet.balance, plan.ambush_left()])
	return lines


## The balance after the tray: four ways, this time, the haggle, the next state
func ransom_lines() -> Array[String]:
	var lines: Array[String] = []
	if plan.event.is_empty():
		return lines
	var ways := plan.compare()
	var names := [tx("w_none"), tx("w_neg"), tx("w_haggle"), tx("w_both")]
	for i in ways.size():
		lines.append(tx("e_way") % [names[i], int(ways[i]["due"])] + _used(ways[i]))
	var q := plan.current_quote()
	lines.append(tx("e_now") % [int(q["items"]), int(q["neg_extra"]), int(q["haggle_off"]), int(q["due"])])
	if int(q["over"]) > 0:
		lines.append(tx("e_over") % int(q["over"]))
	if int(q["neg_extra"]) > 0:
		var capped := int(q["neg_extra"]) < floori(float(int(q["top"]) * P07FaithlessChoice.NEG_EXTRA_PCT) / 100.0)
		lines.append(tx("e_neg_item") % item_name(plan.neg_item()).trim_prefix("【").trim_suffix("】") + (tx("e_neg_cap") if capped else ""))
	var hw := plan.haggle_why()
	lines.append((tx("e_haggle_on") if plan.haggle_on else tx("e_haggle_off")) if hw == "" else tx("h_" + hw))
	if hw == "":
		lines.append(tx("e_haggle_save") % plan.haggle_saving())     # QA-Faithless-Choice: what it really saves
	var spend := 1 if int(q["haggle_off"]) > 0 else 0
	lines.append(tx("e_next") % [plan.run.wallet.balance - int(q["due"]), plan.ambush_left() - spend])
	return lines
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


## QA-Faithless-Choice: a chip on this dark slate; the pressed (sunk, dark) face takes the light ink so the
## picked card / tray item stays readable
func _chip(label: String, handler: Callable) -> StoneChip:
	var b := StoneChip.make(label, handler) as StoneChip
	b.set_state_ink("on", INK)
	return b


func _flow(box: Node, nm: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _refresh_list() -> void:
	_clear(_list)
	card_keys.clear()
	generic_keys.clear()
	take_key = null
	cancel_key = null
	if plan.run == null:
		return
	for line in facts():
		_line_in(_list, line, 16, INK)
	_line_in(_list, slot_line(), 17, GOLD)
	var st := plan.slot_now()
	var on_slot := String(st["kind"]) == P07FaithlessChoice.K_SLOT
	for kind in [P07FaithlessChoice.PASSIVE, P07FaithlessChoice.SPECIAL]:
		var rows := plan.card_rows().filter(func(r): return String(r["kind"]) == kind and String(r["state"]) != P07FaithlessChoice.C_HIDDEN)
		if rows.is_empty():
			continue
		_line_in(_list, tx("g_" + kind), 16, GOLD)
		for row in rows:
			var cid := String(row["id"])
			var state := String(row["state"])
			if state == P07FaithlessChoice.C_OPEN and on_slot:
				var flow := _flow(_list, "Card" + cid)
				var b := _chip(card_name(cid), func(): select(cid))
				b.set_pressed_no_signal(selected == cid)
				card_keys[cid] = b
				flow.add_child(b)
				_line_in(_list, tx("r_" + cid) + (tx("s_" + String(row["why"])) if String(row["why"]) != "" else ""), 15, INK)
			else:
				var tag := ""
				match state:
					P07FaithlessChoice.C_RULES:
						tag = tx("s_rules") + (tx("s_" + String(row["why"])) if String(row["why"]) != "" else "")
					P07FaithlessChoice.C_TAKEN:
						tag = tx("s_taken")
					_:
						tag = tx("s_closed")
				_line_in(_list, "%s · %s" % [card_name(cid), tag], 15, DIM)
				_line_in(_list, tx("r_" + cid), 14, DIM)
	if plan.practice_level().pending() > 0:
		_line_in(_list, tx("g_generic"), 16, GOLD)
		var flow := _flow(_list, "Generic")
		var ids := plan.generic_ids()
		for i in ids.size():
			var k := "g%d" % i
			var b := _chip(card_name(ids[i]), func(): select(k))
			b.set_pressed_no_signal(selected == k)
			generic_keys.append(b)
			flow.add_child(b)
	_confirm_head = null
	if selected != "":
		for line in preview_lines():
			var label := _line_in(_list, line, 15, GOLD)
			if _confirm_head == null:
				_confirm_head = label     # the line with the card's name

		var row := _flow(_list, "Confirm")
		take_key = UiTheme.make_stone_button(tx("k_take"), take)
		cancel_key = UiTheme.make_stone_button(tx("k_cancel"), cancel)
		row.add_child(take_key)
		row.add_child(cancel_key)


func _refresh_right() -> void:
	_clear(_right)
	haggle_key = null
	pay_key = null
	refuse_key = null
	tray_keys.clear()
	if plan.run == null:
		return
	if flash != "":
		_line_in(_right, flash, 16, GOLD)
	_extra_section()
	_ransom_section()
	_log_section()


## What a practice built on this one shows above the ransom (nothing here)
func _extra_section() -> void:
	pass


func _ransom_section() -> void:
	for line in ransom_head():
		_line_in(_right, line, 16, INK)
	if not plan.event.is_empty():
		var rows := plan.tray_rows().filter(func(r): return String(r["why"]) == "")
		_line_in(_right, tx("e_tray") if not rows.is_empty() else tx("e_tray_none"), 15, GOLD)
		var flow := _flow(_right, "Tray")
		for row in rows:
			var uid := int(row["uid"])
			var b := _chip(tx("e_item") % [item_name(uid), int(row["value"])], func(): toggle_tray(uid))
			b.set_pressed_no_signal(bool(row["on"]))
			tray_keys[uid] = b
			flow.add_child(b)
	for line in ransom_lines():
		_line_in(_right, line, 16, INK)
	if not plan.event.is_empty():
		var row := _flow(_right, "Pay")
		haggle_key = UiTheme.make_stone_button(tx("k_haggle"), toggle_haggle)
		haggle_key.disabled = plan.haggle_why() != ""
		pay_key = UiTheme.make_stone_button(tx("k_pay"), pay)
		refuse_key = UiTheme.make_stone_button(tx("k_refuse"), refuse)
		for k in [haggle_key, pay_key, refuse_key]:
			row.add_child(k)


func _log_section() -> void:
	for i in mini(SHOWN, log_lines.size()):
		_line_in(_right, log_lines[i], 15, GOLD if i == 0 else DIM)


func _refresh() -> void:
	if _list == null or plan == null:
		return
	_refresh_list()
	_refresh_right()
	var on := plan.run != null
	advance_key.disabled = not on or not plan.event.is_empty() or String(plan.slot_now()["kind"]) == P07FaithlessChoice.K_SLOT
	event_key.disabled = not on or not plan.event.is_empty()
	reload_key.disabled = not on
	chapter_key.disabled = not on or not plan.event.is_empty()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0     # each step starts at the top of the column
	(_list.get_parent() as ScrollContainer).scroll_vertical = 0
	# QA-Faithless-Choice: with a ransom open, the Haggle / Pay / Refuse row must be whole on the first screen;
	# scroll down only as far as that takes, over the next frames while the column lays out
	_list_goal = _list_mode
	_list_mode = ""
	_keys_frames = KEYS_FRAMES if pay_key != null or _list_goal != "" else 0


## QA-Faithless-Choice: each frame while the columns settle after a refresh
func _settle_frame() -> void:
	if _keys_frames <= 0:
		return
	_keys_frames -= 1
	keys_into_view()
	list_into_view()


## QA-Faithless-Choice: scroll the right column from the top just far enough that the whole key row shows (stays at
## the top when it already does; nothing when no ransom is open). Recomputed each frame while the column settles
func keys_into_view() -> void:
	if pay_key == null or not is_instance_valid(pay_key) or _right == null:
		return
	var sc := _right.get_parent() as ScrollContainer
	var row := pay_key.get_parent() as Control
	sc.scroll_vertical = maxi(0, int(ceil(row.position.y + row.size.y + KEYS_PAD - sc.size.y)))


## QA-Faithless-Choice: the card list after a card was clicked: scroll so the line with its name, the preview and
## Take it / Cancel all show (just far enough; if they cannot all fit, the name line goes to the top). After Cancel:
## back to where the list stood when the card was clicked
func list_into_view() -> void:
	if _list == null:
		return
	var sc := _list.get_parent() as ScrollContainer
	match _list_goal:
		"confirm":
			if _confirm_head == null or not is_instance_valid(_confirm_head) or take_key == null or not is_instance_valid(take_key):
				return
			var row := take_key.get_parent() as Control
			var top := _confirm_head.position.y - KEYS_PAD
			var bottom := row.position.y + row.size.y + KEYS_PAD
			sc.scroll_vertical = maxi(0, int(ceil(minf(top, bottom - sc.size.y))))
		"back":
			sc.scroll_vertical = _list_back
#endregion
