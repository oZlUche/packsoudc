## P07-L2-12 the appraiser's "which slot to look at, how to spend the one appraisal" practice window. Marked "practice
## only". One practice trip of three chapters; two halves (chips at the top):
## Look (A1). Left: the cards held at the five qual slots (08P1's category), the pieces (press: select), the selected
## piece's slots (press one, or two with 08P2), 08S4's floor price on a slot and category, precheck / put on / take
## off / process once (sample), confirm or cancel a previewed precheck, the three layouts, fight, next chapter, undo,
## save and read back, the sample routes. Right: chapter, prechecks left, the next ordinary searches' encounter
## chances, 08P1's shield and 08P3's bonus now, the preview (what the precheck shows and costs), every piece's
## affixes, source, place, slots looked at and why not, the last fight, the prechecks done.
## Appraise (A2). Left: the cards held, the pieces that can take the trip's one appraisal, their slots, 08S1's
## category, 08S2, reveal or cancel, then keep the original or take a result, after a refusal 08S3 on another piece
## or leave it. Right: the appraisal's state, the options with their chances (original weights and now), the results,
## every piece and why not, the pieces before and now with their processing history.
## Keys: [Start over], [Back]. Nothing is saved outside the window. Opened by tools/p07/p07_appraiser_check.gd and tests.
class_name P07AppraiserCheckWindow
extends Window

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const K := preload("res://core/run/faith/p07_appraiser_check_cards.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const C := preload("res://core/run/faith/p07_appraiser_check_check.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const MAX_HELD := 5

const LOOK := "look"
const APPRAISE := "appraise"
const HALVES: Array[String] = [LOOK, APPRAISE]

const TEXT := {
	"title": {"zh": "鉴宝师 · 预查与鉴定（演练）", "en": "Appraiser · precheck and appraisal (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 收获、加工、对手与标了构造的数值只供演练", "en": "Practice only, no real run · finds, processing, foe and constructed numbers are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"mode_look": {"zh": "先看哪个槽（A1）", "en": "Which slot first (A1)"},
	"mode_appraise": {"zh": "一次鉴定（A2）", "en": "One appraisal (A2)"},
	"g_held": {"zh": "持牌（明确无信，五个质变位，每位一张）", "en": "Cards held (explicitly faithless, five qual slots, one each)"},
	"slot": {"zh": "%d 级 %s", "en": "Lv %d %s"},
	"generic": {"zh": "通用", "en": "Generic"},
	"m_full": {"zh": "五个质变位都满了，先放下一张", "en": "All five slots are taken; drop a card first"},
	"g_cat": {"zh": "%s 锁定的类别（本趟不变）", "en": "%s's category (fixed for the trip)"},
	"g_pieces": {"zh": "第 %d 章 · 件（点一下选中）", "en": "Chapter %d · pieces (press to select)"},
	"piece": {"zh": "%d %s", "en": "%d %s"},
	"g_slots": {"zh": "%d %s 的槽（%s）", "en": "Slots of %d %s (%s)"},
	"slots_one": {"zh": "点一个", "en": "press one"},
	"slots_two": {"zh": "最多点两个", "en": "press up to two"},
	"slot_chip": {"zh": "槽 %d %s", "en": "Slot %d %s"},
	"no_slot_here": {"zh": "这件没有能看的槽", "en": "No slot to look at on this piece"},
	"s4_chip": {"zh": "%s 槽 %d %s", "en": "%s slot %d %s"},
	"k_check": {"zh": "预查", "en": "Precheck"},
	"k_on": {"zh": "装上", "en": "Put on"},
	"k_off": {"zh": "卸下", "en": "Take off"},
	"k_process": {"zh": "加工一次（样本）", "en": "Process once (sample)"},
	"pick_one": {"zh": "先选一件", "en": "Select a piece first"},
	"pick_slot": {"zh": "先点一个槽", "en": "Press a slot first"},
	"g_confirm": {"zh": "确认这次预查？", "en": "Confirm this precheck?"},
	"k_yes": {"zh": "确认", "en": "Confirm"},
	"k_no": {"zh": "取消", "en": "Cancel"},
	"g_layout": {"zh": "装备区布局", "en": "Equipment area layout"},
	"lay_edge": {"zh": "都贴外圈", "en": "All on the rim"},
	"lay_inner": {"zh": "阔剑 2 挪进内层", "en": "Broadsword 2 moved in"},
	"lay_crowded": {"zh": "短剑挤进鸢盾的包", "en": "Shortsword in the shield's bag"},
	"k_fight": {"zh": "开战", "en": "Fight"},
	"k_next": {"zh": "下一章", "en": "Next chapter"},
	"k_undo": {"zh": "撤回", "en": "Undo"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读档", "en": "Read back"},
	"g_routes": {"zh": "样本路线（持牌并使用）", "en": "Sample routes (cards held and used)"},
	"route_a1": {"zh": "预查三件再开战", "en": "Three prechecks, then a fight"},
	"route_a2": {"zh": "鉴定、拒绝、另看一件", "en": "Appraise, refuse, look at another"},
	"route_a2_take": {"zh": "并排鉴定取一条", "en": "Side by side, take one"},
	"m_done": {"zh": "已确认", "en": "Done"},
	"m_cancel": {"zh": "已取消，什么都没变", "en": "Cancelled; nothing changed"},
	"m_nothing": {"zh": "没有可撤回的", "en": "Nothing to undo"},
	"m_saved": {"zh": "已存档：第 %d 章，本章预查剩 %d 次，鉴定%s", "en": "Saved: chapter %d, %d prechecks left, appraisal %s"},
	"m_no_save": {"zh": "还没有存档", "en": "Nothing saved yet"},
	"m_loaded": {"zh": "已读回，与存档时一致", "en": "Read back, as it was saved"},
	"m_load_bad": {"zh": "读回与存档不一致", "en": "The read-back differs from the save"},
	"status": {"zh": "第 %d 章 · 本章预查剩 %d 次 · 布局：%s", "en": "Chapter %d · %d prechecks left · layout: %s"},
	"chance": {"zh": "后续普通搜索遇敌：%s", "en": "Later ordinary searches' encounter chance: %s"},
	"p1_now": {"zh": "%s 开战时 %d 盾（%d 件）", "en": "%s %d shield at the fight's start (%d pieces)"},
	"p3_now": {"zh": "%s 武器直接伤害 +%d%%（%d 件）", "en": "%s weapon direct damage +%d%% (%d pieces)"},
	"g_preview": {"zh": "预查会看到", "en": "The precheck would show"},
	"pv_slot": {"zh": "槽 %d（%s）：数值 %d 条，空间 %d 条", "en": "Slot %d (%s): numeric %d, space %d"},
	"pv_s4": {"zh": "%s %s：最低 %s，最高 %s（只看范围，不生成词条）", "en": "%s %s: lowest %s, highest %s (a range only, no affix made)"},
	"pv_cost": {"zh": "花 1 次预查（本章剩 %d → %d）", "en": "Costs 1 precheck (left this chapter %d → %d)"},
	"pv_again": {"zh": "这些槽都看过了：再看不花次数", "en": "All these slots were looked at: a look again is free"},
	"pv_p4": {"zh": "%s 下一次普通搜索遇敌 %d%% → %d%%", "en": "%s next ordinary search's encounter %d%% → %d%%"},
	"g_piece_rows": {"zh": "每件", "en": "Every piece"},
	"row_piece": {"zh": "%d %s · %s · %s · %s · 加工 %d 次", "en": "%d %s · %s · %s · %s · processed %d"},
	"row_seen": {"zh": "看过槽 %s", "en": "slots looked at %s"},
	"row_not": {"zh": "不能预查：%s", "en": "no precheck: %s"},
	"src_search": {"zh": "本局搜得", "en": "found this trip"},
	"src_warehouse": {"zh": "仓库带入", "en": "brought along"},
	"on": {"zh": "在装备区", "en": "on the board"},
	"off": {"zh": "没装", "en": "off the board"},
	"none": {"zh": "无", "en": "none"},
	"g_fight": {"zh": "上一场战斗（构造的 185 生命鉴宝师，构造对手每 1.5 秒打 150，6 秒）", "en": "The last fight (a constructed 185 Health appraiser, a constructed foe hitting 150 every 1.5 s, 6 s)"},
	"fight_line": {"zh": "开场盾 %d，吸收 %s · 武器加成 +%d%% · 武器直接伤害 %s · 结束生命 %s", "en": "Opening shield %d, took %s · weapon bonus +%d%% · weapon direct damage %s · Health at the end %s"},
	"g_log": {"zh": "预查记录", "en": "Prechecks done"},
	"log_line": {"zh": "第 %d 章 %d %s 槽 %s%s", "en": "Chapter %d %d %s slot %s%s"},
	"log_again": {"zh": "（再看）", "en": " (again)"},
	"log_s4": {"zh": " · 看底价 %s %s 到 %s", "en": " · floor price %s %s to %s"},
	"g_a_state": {"zh": "本趟鉴定：%s", "en": "This trip's appraisal: %s"},
	"st_": {"zh": "未用", "en": "not used"},
	"st_shown": {"zh": "结果待定", "en": "results waiting"},
	"st_refused": {"zh": "已拒绝，可另看一件", "en": "refused; another piece may be looked at"},
	"st_done": {"zh": "已用", "en": "spent"},
	"g_a_pieces": {"zh": "能鉴定的件（皮箱 3×2，鉴定镜占 1 格）", "en": "Pieces that can take it (trunk 3×2, the mirror takes 1 cell)"},
	"a_none": {"zh": "没有能鉴定的件", "en": "No piece can take it"},
	"g_a_slots": {"zh": "%d %s 的槽（点一个）", "en": "Slots of %d %s (press one)"},
	"g_a_cards": {"zh": "抽取前", "en": "Before the draw"},
	"s1_chip": {"zh": "%s 指定%s", "en": "%s name %s"},
	"s2_chip": {"zh": "%s 并排两条", "en": "%s two side by side"},
	"k_reveal": {"zh": "揭晓", "en": "Reveal"},
	"g_results": {"zh": "留原条，或取一条", "en": "Keep the original or take one"},
	"k_keep": {"zh": "留原条 %s", "en": "Keep %s"},
	"k_take": {"zh": "取 %s", "en": "Take %s"},
	"g_other": {"zh": "%s：另一件（按原权重抽一条，不能返回）", "en": "%s: another piece (one by the original weights, no way back)"},
	"k_other": {"zh": "另看这件", "en": "Look at this one"},
	"k_leave": {"zh": "不看了", "en": "Leave it"},
	"g_odds": {"zh": "%d %s 槽 %d（%s）的候选", "en": "Options for %d %s slot %d (%s)"},
	"odd_line": {"zh": "%s（这件加 %s）：原 %s → 现在 %s", "en": "%s (adds %s here): original %s → now %s"},
	"odd_two": {"zh": " · 两条里有它 %s", "en": " · among the two %s"},
	"odd_shows": {"zh": "揭晓给出 %d 条，用掉本趟这一次；揭晓前取消不扣", "en": "The reveal shows %d and spends this trip's one; cancelling before it costs nothing"},
	"g_shown": {"zh": "抽到", "en": "Drawn"},
	"gave_up": {"zh": "放弃了：%s", "en": "Given up: %s"},
	"took": {"zh": "%d %s 槽 %d：%s → %s（按一次刷新记账）", "en": "%d %s slot %d: %s → %s (counts as one refresh)"},
	"g_ident": {"zh": "前后对照（编号、词条、加工次数、历史）", "en": "Before and now (uid, affixes, processing, history)"},
	"ident_line": {"zh": "%s %d %s · %s · 加工 %d 次 · %s", "en": "%s %d %s · %s · processed %d · %s"},
	"ident_same": {"zh": "%d %s · %s · 加工 %d 次 · 未变", "en": "%d %s · %s · processed %d · unchanged"},
	"then": {"zh": "原先", "en": "Before"},
	"now": {"zh": "现在", "en": "Now"},
	"h_refresh": {"zh": "第 %d 章鉴定 槽 %d %s→%s", "en": "ch %d appraisal slot %d %s→%s"},
	"h_process": {"zh": "第 %d 章加工（样本）", "en": "ch %d processing (sample)"},
	"g_a_rows": {"zh": "每件能否鉴定", "en": "Every piece"},
	"a_row": {"zh": "%d %s · %s", "en": "%d %s · %s"},
	"can": {"zh": "可以", "en": "can"},
	"g_eight": {"zh": "八张对照：无牌 / 持牌未用 / 使用", "en": "Eight cards: no card / held, not used / used"},
	"eight_row": {"zh": "%s %s：%s / %s · %s / %s", "en": "%s %s: %s / %s · %s / %s"},
	"eight_diff": {"zh": "应测 8 张，实测 %d 张，差集 %s", "en": "8 expected, %d tested, missing %s"},
	"aff": {"zh": "%s+%s", "en": "%s +%s"},
}

const CARD_TEXT := {
	"08P1": [{"zh": "专看一类", "en": "One category"}, {"zh": "选牌时锁一个类别；已预查且该类词条正在生效的装备每件开场盾 3，最多 4 件", "en": "Lock a category at the pick; each prechecked piece with an affix of it in force: 3 opening shield, 4 at most"}],
	"08P2": [{"zh": "双样", "en": "Two samples"}, {"zh": "一次预查看同一件最多两个槽，只花 1 次", "en": "One precheck shows up to two slots of a piece for 1"}],
	"08P3": [{"zh": "惜物", "en": "Spare it"}, {"zh": "已预查、取得后未加工的本局装备在装备区每件武器直接伤害 +2%，最多 4 件", "en": "Each prechecked, unprocessed find of this trip on the board: +2% weapon direct damage, 4 at most"}],
	"08P4": [{"zh": "行家", "en": "Expert"}, {"zh": "本章每预查一件不同的，后续普通搜索遇敌减 1 个百分点，最多 3", "en": "Each different piece prechecked this chapter: later ordinary searches' encounter −1 point, 3 at most"}],
	"08S1": [{"zh": "定向鉴定", "en": "Aimed appraisal"}, {"zh": "抽取前指定一个合法类别，其权重 ×2", "en": "Before the draw name a legal category: its weight ×2"}],
	"08S2": [{"zh": "并排鉴定", "en": "Side by side"}, {"zh": "同槽不放回抽两条不同的，留原条或取一条；至少两条才能用", "en": "Two different results from the same slot without putting back; keep or take one; needs two"}],
	"08S3": [{"zh": "另看一件", "en": "Another piece"}, {"zh": "拒绝后放弃全部初选，对另一件按原权重抽一条，不能返回", "en": "After a refusal give up every first result; one on another piece by the original weights, no way back"}],
	"08S4": [{"zh": "看底价", "en": "Floor price"}, {"zh": "预查时选一个槽的一类，只给最低与最高", "en": "In a precheck pick a slot's category: lowest and highest only"}],
}
const METRIC_TEXT := {
	"shield": {"zh": "开场盾吸收", "en": "opening shield taken"},
	"slots": {"zh": "一次看到的槽", "en": "slots seen in one"},
	"dealt": {"zh": "武器直接伤害", "en": "weapon direct damage"},
	"chance": {"zh": "下次普通搜索遇敌 %", "en": "next ordinary search encounter %"},
	"ranges": {"zh": "给出的范围", "en": "ranges given"},
	"space_permille": {"zh": "空间类抽中（千分）", "en": "space drawn (per mille)"},
	"results": {"zh": "一次给出的备选", "en": "results shown at once"},
	"results_seen": {"zh": "本趟看到的备选", "en": "results seen this trip"},
}
const CAT_TEXT := {"numeric": {"zh": "数值", "en": "numeric"}, "space": {"zh": "空间", "en": "space"}}
const AFF_TEXT := {"flat": {"zh": "固定", "en": "Flat"}, "pct": {"zh": "比例", "en": "Pct"}, "edge": {"zh": "贴边", "en": "Edge"},
	"room": {"zh": "留白", "en": "Room"}}
const WHY_TEXT := {
	"gone": {"zh": "不在手", "en": "not carried"},
	"no_slot": {"zh": "没有随机槽", "en": "no random slot"},
	"source": {"zh": "不是本局搜得", "en": "not found this trip"},
	"empty": {"zh": "没有可看的槽", "en": "no slot to look at"},
	"fixed": {"zh": "固定槽", "en": "a fixed slot"},
	"bad_slot": {"zh": "没有这个槽", "en": "no such slot"},
	"slot_empty": {"zh": "这个槽没有合法替代", "en": "no legal replacement there"},
	"too_many": {"zh": "一次只看一个槽（双样最多两个）", "en": "One slot a precheck (two with Two samples)"},
	"no_checks": {"zh": "本章三次预查用完了", "en": "This chapter's three prechecks are spent"},
	"not_held": {"zh": "没有这张牌", "en": "That card is not held"},
	"s4_slot": {"zh": "看底价要选这次预查的槽", "en": "Floor price needs a slot of this precheck"},
	"s4_cat": {"zh": "这个槽没有这一类候选", "en": "No option of that category there"},
	"s4_again": {"zh": "再看不算新的预查，不能看底价", "en": "A look again is no new precheck: no floor price"},
	"processed": {"zh": "取得后加工过", "en": "processed since taken"},
	"trunk": {"zh": "放不进皮箱", "en": "does not fit in the trunk"},
	"used": {"zh": "本趟的鉴定已经用了", "en": "This trip's appraisal is spent"},
	"pending": {"zh": "先定留原条还是取一条", "en": "Keep or take a result first"},
	"s1_cat": {"zh": "这个槽没有这一类候选", "en": "No option of that category there"},
	"s2_few": {"zh": "不到两条候选", "en": "Fewer than two options"},
	"not_shown": {"zh": "没有待定的结果", "en": "No result waiting"},
	"not_refused": {"zh": "只在拒绝之后", "en": "Only right after a refusal"},
	"same": {"zh": "要另一件", "en": "Another piece"},
	"pick": {"zh": "没有这一条", "en": "No such result"},
	"last_chapter": {"zh": "演练只有三章", "en": "The practice has three chapters"},
	"spot": {"zh": "那个位置被占了", "en": "Its place is taken"},
	"on": {"zh": "已经在装备区", "en": "Already on the board"},
	"off": {"zh": "不在装备区", "en": "Not on the board"},
	"no_piece": {"zh": "没有这件", "en": "No such piece"},
	"cat": {"zh": "这张图给不出这一类", "en": "This map gives no such category"},
	"not_rolled": {"zh": "没有随机槽，不能加工", "en": "No random slot to process"},
	"hidden": {"zh": "这张图没有任何合法类别，牌不出现", "en": "This map has no legal category: the card is hidden"},
	"taken": {"zh": "这张已经拿了", "en": "Taken already"},
}
const ROUTES := {
	"a1": {"half": LOOK, "cards": ["08P1", "08P2", "08P3", "08P4", "08S4"], "cat": "numeric", "acts": [
		["check", 1, [0], {}], ["check", 2, [0, 1], {}], ["check", 4, [0], {"slot": 0, "cat": "space"}], ["fight", {}]]},
	"a2": {"half": APPRAISE, "cards": ["08S1", "08S2", "08S3"], "cat": "", "acts": [
		["appraise", 1, 0, {"s1": "space", "s2": true}], ["appraise_take", -1], ["appraise_other", 8, 0]]},
	"a2_take": {"half": APPRAISE, "cards": ["08S1", "08S2"], "cat": "", "acts": [
		["appraise", 1, 0, {"s2": true}], ["appraise_take", 1]]},
}
const ROUTE_KEYS: Array[String] = ["a1", "a2", "a2_take"]

var half := LOOK
var st: Dictionary = {}
var practice: P07AppraiserCheckPractice = null
var start_pieces: Array = []
var last_fight: Dictionary = {}
var saved: Dictionary = {}
var message := ""
var _eight: Dictionary = {}

var half_keys: Dictionary = {}
var card_keys: Dictionary = {}
var cat_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var s4_keys: Dictionary = {}
var do_keys: Dictionary = {}
var confirm_keys: Dictionary = {}
var layout_keys: Dictionary = {}
var act_keys: Dictionary = {}
var route_keys: Dictionary = {}
var a_piece_keys: Dictionary = {}
var a_slot_keys: Dictionary = {}
var s1_keys: Dictionary = {}
var s2_keys: Dictionary = {}
var reveal_keys: Dictionary = {}
var result_keys: Dictionary = {}
var other_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _keep_left := 0
var _reveal_at: Control = null
var _seen := ""
var _opened_with := LOOK


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func why_text(why: String) -> String:
	return UiText.pick(WHY_TEXT[why], why) if WHY_TEXT.has(why) else why


static func card_name(id: String) -> String:
	if id == K.GENERIC:
		return tx("generic")
	return "【%s】" % UiText.pick(CARD_TEXT[id][0], id) if CARD_TEXT.has(id) else id


static func card_rule(id: String) -> String:
	return UiText.pick(CARD_TEXT[id][1], "") if CARD_TEXT.has(id) else ""


static func cat_name(c: String) -> String:
	return UiText.pick(CAT_TEXT[c], c) if CAT_TEXT.has(c) else c


static func aff_name(a: String) -> String:
	return UiText.pick(AFF_TEXT[a], a) if AFF_TEXT.has(a) else a


static func item_name(id: String) -> String:
	var def := R.def_of(id)
	return Names.of(def, UiText.lang) if def != null else id


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func pc(v: float) -> String:
	return ("%.1f" % (v * 100.0)) + "%"


static func roll_text(r: Dictionary) -> String:
	var id := String(r.get("id", ""))
	return tx("aff") % [aff_name(id), str(int(r.get("value", 0))) + ("%" if id == "pct" else "")]


static func rolls_text(rolls: Array) -> String:
	var parts: PackedStringArray = []
	for r in rolls:
		parts.append(roll_text(r))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


static func open(host: Node, at: String = LOOK) -> P07AppraiserCheckWindow:
	if host == null:
		return null
	var w := P07AppraiserCheckWindow.new()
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
	_opened_with = at
	_begin(at)
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	# never shown, never disabled: a disabled mode would widen the column to its widest key and run it into the other
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


static func _blank(cards: Array, cat: String) -> Dictionary:
	return {"cards": cards.duplicate(), "cat": cat, "acts": [], "sel": 0, "slots": [], "s4": {}, "pend": false,
		"a_sel": 0, "a_slot": -1, "s1": "", "s2": false, "o_sel": 0, "o_slot": -1, "preset": ""}


func _begin(at: String) -> void:
	start_pieces = PC.start()
	saved = {}
	message = ""
	if ROUTES.has(at):
		pick_route(at)
		return
	half = APPRAISE if at == APPRAISE else LOOK
	var trip: Array = K.TRIPS[K.TRIP_APPRAISE if half == APPRAISE else K.TRIP_LOOK]
	var cards: Array = []
	for c in trip:
		if String(c) != K.GENERIC:
			cards.append(String(c))
	st = _blank(cards, "numeric")
	_replay()


#region acts
func pick_half(m: String) -> void:
	if _closed or not HALVES.has(m) or m == half:
		return
	half = m
	message = ""
	_refresh()


## Hold or drop a card (five at most); every act kept is played again
func toggle_card(c: String) -> void:
	if _closed or not K.ALL.has(c):
		return
	var held: Array = st["cards"]
	message = ""
	if held.has(c):
		held.erase(c)
	elif held.size() >= MAX_HELD:
		message = tx("m_full")
	else:
		held.append(c)
	st["preset"] = ""
	_replay()


func pick_cat(c: String) -> void:
	if _closed or String(st["cat"]) == c:
		return
	st["cat"] = c
	st["preset"] = ""
	message = ""
	_replay()


func select(uid: int) -> void:
	if _closed:
		return
	st["sel"] = 0 if int(st["sel"]) == uid else uid
	st["slots"] = []
	st["s4"] = {}
	st["pend"] = false
	message = ""
	_refresh()


## Press a slot of the selected piece: one, or up to two with 08P2
func toggle_slot(i: int) -> void:
	if _closed:
		return
	var slots: Array = st["slots"]
	var top := int(R.NUMBERS["p2_slots"]) if practice.holds(R.P2) else 1
	if slots.has(i):
		slots.erase(i)
	else:
		if slots.size() >= top:
			slots.pop_front()
		slots.append(i)
	if not (st["s4"] as Dictionary).is_empty() and not slots.has(int(st["s4"]["slot"])):
		st["s4"] = {}
	st["pend"] = false
	message = ""
	_refresh()


func toggle_s4(slot: int, cat: String) -> void:
	if _closed:
		return
	var cur: Dictionary = st["s4"]
	st["s4"] = {} if int(cur.get("slot", -1)) == slot and String(cur.get("cat", "")) == cat else {"slot": slot, "cat": cat}
	st["pend"] = false
	message = ""
	_refresh()


## Preview the precheck of the pressed slots (nothing is spent until confirmed)
func ask_check() -> void:
	if _closed:
		return
	message = ""
	if int(st["sel"]) <= 0:
		message = tx("pick_one")
	elif (st["slots"] as Array).is_empty():
		message = tx("pick_slot")
	else:
		var why := String(preview()["why"])
		if why != R.X_OK:
			message = why_text(why)
		else:
			st["pend"] = true
	_refresh()


func preview() -> Dictionary:
	if int(st["sel"]) <= 0 or (st["slots"] as Array).is_empty():
		return {}
	return practice.check_look(int(st["sel"]), st["slots"], st["s4"])


func confirm() -> void:
	if _closed or not bool(st["pend"]):
		return
	_act(["check", int(st["sel"]), (st["slots"] as Array).duplicate(), (st["s4"] as Dictionary).duplicate()])
	if message == "":
		message = tx("m_done")
		_refresh()


func cancel() -> void:
	if _closed:
		return
	st["pend"] = false
	st["slots"] = []
	st["s4"] = {}
	st["a_slot"] = -1
	st["s1"] = ""
	st["s2"] = false
	message = tx("m_cancel")
	_refresh()


## put on / take off / process the selected piece
func do_sel(verb: String) -> void:
	var uid := int(st["sel"])
	if uid <= 0:
		message = tx("pick_one")
		_refresh()
		return
	_act([verb, uid])


func set_layout(lay: String) -> void:
	_act(["layout", lay])


func fight_now() -> void:
	_act(["fight", {}])


func next_now() -> void:
	_act(["chapter"])


func pick_a(uid: int) -> void:
	if _closed:
		return
	st["a_sel"] = 0 if int(st["a_sel"]) == uid else uid
	st["a_slot"] = -1
	st["s1"] = ""
	st["s2"] = false
	message = ""
	_refresh()


func pick_a_slot(i: int) -> void:
	if _closed:
		return
	st["a_slot"] = -1 if int(st["a_slot"]) == i else i
	st["s1"] = ""
	st["s2"] = false
	message = ""
	_refresh()


func toggle_s1(c: String) -> void:
	if _closed:
		return
	st["s1"] = "" if String(st["s1"]) == c else c
	message = ""
	_refresh()


func toggle_s2() -> void:
	if _closed:
		return
	st["s2"] = not bool(st["s2"])
	message = ""
	_refresh()


func _a_opts() -> Dictionary:
	var o := {}
	if String(st["s1"]) != "":
		o["s1"] = String(st["s1"])
	if bool(st["s2"]):
		o["s2"] = true
	return o


func a_look() -> Dictionary:
	if int(st["a_sel"]) <= 0 or int(st["a_slot"]) < 0:
		return {}
	return practice.appraise_look(int(st["a_sel"]), int(st["a_slot"]), _a_opts())


func reveal() -> void:
	if int(st["a_sel"]) <= 0 or int(st["a_slot"]) < 0:
		message = tx("pick_slot")
		_refresh()
		return
	_act(["appraise", int(st["a_sel"]), int(st["a_slot"]), _a_opts()])


## Keep the original (-1) or take result [param k]
func take_result(k: int) -> void:
	_act(["appraise_take", k])


func pick_other(uid: int) -> void:
	if _closed:
		return
	st["o_sel"] = 0 if int(st["o_sel"]) == uid else uid
	st["o_slot"] = -1
	message = ""
	_refresh()


func pick_other_slot(i: int) -> void:
	if _closed:
		return
	st["o_slot"] = -1 if int(st["o_slot"]) == i else i
	message = ""
	_refresh()


func look_other() -> void:
	if int(st["o_sel"]) <= 0 or int(st["o_slot"]) < 0:
		message = tx("pick_slot")
		_refresh()
		return
	_act(["appraise_other", int(st["o_sel"]), int(st["o_slot"])])


func leave_other() -> void:
	_act(["appraise_end"])


## One act on the practice; kept when it goes, else its reason is the message
func _act(a: Array) -> void:
	if _closed:
		return
	message = ""
	var why := _apply(practice, a)
	if why == R.X_OK:
		(st["acts"] as Array).append(a)
		st["preset"] = ""
		st["pend"] = false
		if String(a[0]) == "check":
			st["slots"] = []
			st["s4"] = {}
		if String(a[0]).begins_with("appraise"):
			st["a_slot"] = -1
			st["s1"] = ""
			st["s2"] = false
			st["o_sel"] = 0
			st["o_slot"] = -1
	else:
		message = why_text(why)
	_refresh()


func _apply(p: P07AppraiserCheckPractice, a: Array) -> String:
	if String(a[0]) == "fight":
		var res := p.fight(a[1])
		if String(res["why"]) == R.X_OK:
			last_fight = res["out"]
		return String(res["why"])
	return p.replay(a)


func undo() -> void:
	if _closed:
		return
	var acts: Array = st["acts"]
	if acts.is_empty():
		message = tx("m_nothing")
		_refresh()
		return
	acts.pop_back()
	st["preset"] = ""
	st["pend"] = false
	message = ""
	_replay()


func save_now() -> void:
	if _closed:
		return
	saved = {"text": JSON.stringify(practice.to_dict()), "st": st.duplicate(true), "mark": _mark(practice),
		"fight": last_fight.duplicate(true)}
	message = tx("m_saved") % [practice.chapter(), practice.left(), tx("st_" + practice.appraise_state())]
	_refresh()


func load_saved() -> void:
	if _closed:
		return
	if saved.is_empty():
		message = tx("m_no_save")
		_refresh()
		return
	var parsed: Variant = JSON.parse_string(String(saved["text"]))
	var back := P.from_dict(parsed if parsed is Dictionary else {})
	if _mark(back) != saved["mark"]:
		message = tx("m_load_bad")
		_refresh()
		return
	practice = back
	st = (saved["st"] as Dictionary).duplicate(true)
	st["pend"] = false
	last_fight = (saved["fight"] as Dictionary).duplicate(true)
	message = tx("m_loaded")
	_refresh()


## What a read-back must keep
static func _mark(p: P07AppraiserCheckPractice) -> Array:
	return [p.chapter(), p.left(), p.layout(), (p.record["checks"] as Array).size(), p.plan()["shield"], p.plan()["pct"],
		p.chance(0), p.appraise_state(), A.shown(p.record), JSON.stringify(p.pieces)]


## Start again with [param cards] held (nothing done yet)
func fresh(cards: Array, cat: String = "numeric") -> void:
	if _closed:
		return
	st = _blank(cards.slice(0, MAX_HELD), cat)
	message = ""
	_replay()


func pick_route(route: String) -> void:
	if _closed or not ROUTES.has(route):
		return
	var r: Dictionary = ROUTES[route]
	half = String(r["half"])
	st = _blank(r["cards"], String(r["cat"]) if String(r["cat"]) != "" else "numeric")
	st["acts"] = (r["acts"] as Array).duplicate(true)
	st["preset"] = route
	message = ""
	_replay()


## The trip from the start: the cards, then every act kept (one that no longer goes is dropped)
func _replay(draw_now: bool = true) -> void:
	practice = P.open(st["cards"], {"cat": String(st["cat"])})
	last_fight = {}
	var kept: Array = []
	for a in st["acts"]:
		if _apply(practice, a) == R.X_OK:
			kept.append(a)
	st["acts"] = kept
	if draw_now:
		_refresh()


func restart() -> void:
	if _closed:
		return
	_begin(_opened_with)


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


#region look texts
func status_lines() -> Array[String]:
	var p := practice
	var res: Array[String] = []
	res.append(tx("status") % [p.chapter(), p.left(), tx("lay_" + p.layout())])
	var parts: PackedStringArray = []
	for k in 3:
		parts.append("%d%%" % int(round(p.chance(k))))
	res.append(tx("chance") % " / ".join(parts))
	var plan := p.plan()
	if p.holds(R.P1):
		res.append(tx("p1_now") % [card_name(R.P1), int(plan["shield"]), (plan["p1"]["rows"] as Array).size()])
	if p.holds(R.P3):
		res.append(tx("p3_now") % [card_name(R.P3), int(plan["pct"]), (plan["p3"]["rows"] as Array).size()])
	return res


func preview_lines() -> Array[String]:
	var res: Array[String] = []
	var look := preview()
	if look.is_empty() or String(look["why"]) != R.X_OK:
		return res
	var pc0 := practice.piece(int(st["sel"]))
	for row in look["rows"]:
		var v: Dictionary = row["view"]
		var i := int(row["slot"])
		res.append(tx("pv_slot") % [i, roll_text(pc0["rolls"][i]), int(v["numeric"]), int(v["space"])])
	var s4: Dictionary = look["s4"]
	if not s4.is_empty():
		res.append(tx("pv_s4") % [card_name(R.S4), cat_name(String(s4["cat"])), n(int(s4["min"])), n(int(s4["max"]))])
	if bool(look["again"]):
		res.append(tx("pv_again"))
	else:
		res.append(tx("pv_cost") % [practice.left(), practice.left() - 1])
	var p4: Dictionary = look["p4"]
	if practice.holds(R.P4) and not p4.is_empty():
		res.append(tx("pv_p4") % [card_name(R.P4), int(round(R.chance(0, int(p4["from"])))), int(round(R.chance(0, int(p4["to"]))))])
	return res


func piece_lines() -> Array[String]:
	var res: Array[String] = []
	for row in practice.piece_rows():
		var pc0 := practice.piece(int(row["uid"]))
		var line := tx("row_piece") % [int(row["uid"]), item_name(String(row["id"])), rolls_text(pc0["rolls"]),
			tx("src_" + String(pc0["src"])), tx("on") if bool(row["on"]) else tx("off"), int(row["proc"])]
		var seen: Array = row["seen"]
		if not seen.is_empty():
			line += " · " + tx("row_seen") % ",".join(seen.map(func(x: Variant) -> String: return str(x)))
		if String(row["why"]) != R.X_OK:
			line += " · " + tx("row_not") % why_text(String(row["why"]))
		res.append(line)
	return res


func fight_lines() -> Array[String]:
	var res: Array[String] = []
	if last_fight.is_empty():
		return res
	var f := last_fight
	res.append(tx("fight_line") % [int(f["plan"]["shield"]), n(int(f["shield"])), int(f["plan"]["pct"]), n(int(f["dealt"])),
		n(int(f["my_hp"]))])
	return res


func log_lines() -> Array[String]:
	var res: Array[String] = []
	for raw in practice.record["checks"]:
		var c: Dictionary = raw
		var pc0 := practice.piece(int(c["uid"]))
		var extra := tx("log_again") if bool(c.get("again", false)) else ""
		var s4: Dictionary = c["s4"]
		if not s4.is_empty():
			extra += tx("log_s4") % [cat_name(String(s4["cat"])), n(int(s4["min"])), n(int(s4["max"]))]
		res.append(tx("log_line") % [int(c["ch"]), int(c["uid"]), item_name(String(pc0["id"])),
			",".join((c["slots"] as Array).map(func(x: Variant) -> String: return str(x))), extra])
	if res.is_empty():
		res.append(tx("none"))
	return res
#endregion


#region appraisal texts
func a_status() -> String:
	return tx("g_a_state") % tx("st_" + practice.appraise_state())


func odds_lines() -> Array[String]:
	var res: Array[String] = []
	var look := a_look()
	if look.is_empty():
		return res
	var plain: Array = look["plain"]
	var now: Array = look["rows"]
	for k in plain.size():
		var row: Dictionary = plain[k]
		var line := tx("odd_line") % [roll_text(row), n(int(row["worth"])), pc(float(row["p"])), pc(float(now[k]["p"]))]
		if bool(st["s2"]) and String(look["why"]) == R.X_OK:
			line += tx("odd_two") % pc(float(now[k]["two"]))
		res.append(line)
	if String(look["why"]) == R.X_OK:
		res.append(tx("odd_shows") % int(look["n"]))
	else:
		res.append(why_text(String(look["why"])))
	return res


func shown_lines() -> Array[String]:
	var res: Array[String] = []
	var a: Dictionary = practice.record.get("appraise", {})
	if a.is_empty():
		return res
	var cur := A.current(practice.record)
	var pc0 := practice.piece(int(cur["uid"]))
	var drawn: Array = cur["drawn"]
	res.append("%d %s · %s" % [int(cur["uid"]), item_name(String(pc0["id"])), rolls_text(drawn)])
	if not (a.get("gave_up", []) as Array).is_empty():
		res.append(tx("gave_up") % rolls_text(a["gave_up"]))
	var took: Dictionary = a.get("took", {})
	if not took.is_empty():
		res.append(tx("took") % [int(took["uid"]), item_name(String(practice.piece(int(took["uid"]))["id"])), int(took["slot"]),
			aff_name(String(took["from"])), aff_name(String(took["to"]))])
	return res


static func hist_text(hist: Array) -> String:
	var parts: PackedStringArray = []
	for raw in hist:
		var h: Dictionary = raw
		if String(h["kind"]) == "refresh":
			parts.append(tx("h_refresh") % [int(h["ch"]), int(h["slot"]), aff_name(String(h["from"])), aff_name(String(h["to"]))])
		else:
			parts.append(tx("h_process") % int(h["ch"]))
	return ("；" if UiText.lang == "zh" else "; ").join(parts) if not parts.is_empty() else tx("none")


## The piece the appraisal is on (or selected) and every piece of the same name: before and now
func ident_lines() -> Array[String]:
	var res: Array[String] = []
	var cur := A.current(practice.record)
	var focus := int(cur.get("uid", st["a_sel"]))
	if focus <= 0:
		return res
	var id := String(practice.piece(focus)["id"])
	for raw in practice.pieces:
		var now: Dictionary = raw
		if String(now["id"]) != id:
			continue
		var then := R.piece(start_pieces, int(now["uid"]))
		if A.identity(then) == A.identity(now):
			res.append(tx("ident_same") % [int(now["uid"]), item_name(id), rolls_text(now["rolls"]), int(now["proc"])])
			continue
		for pair in [["then", then], ["now", now]]:
			var p0: Dictionary = pair[1]
			res.append(tx("ident_line") % [tx(String(pair[0])), int(p0["uid"]), item_name(id), rolls_text(p0["rolls"]),
				int(p0["proc"]), hist_text(p0.get("hist", []))])
	return res


func a_row_lines() -> Array[String]:
	var res: Array[String] = []
	for row in practice.appraise_rows():
		var why := String(row["why"])
		res.append(tx("a_row") % [int(row["uid"]), item_name(String(row["id"])), tx("can") if why == R.X_OK else why_text(why)])
	return res


func eight_lines() -> Array[String]:
	if _eight.is_empty():
		_eight = C.eight_ids(C.ALL_IDS)
	var res: Array[String] = []
	for r in _eight["rows"]:
		var m := String(r["metric"])
		var big := m == "shield" or m == "dealt"
		var vals: Array[String] = []
		for k in ["none_unused", "held_unused", "none_used", "used"]:
			vals.append(n(int(r[k])) if big else str(int(r[k])))
		res.append(tx("eight_row") % [card_name(String(r["card"])), UiText.pick(METRIC_TEXT[m], m) if METRIC_TEXT.has(m) else m,
			vals[0], vals[1], vals[2], vals[3]])
	var diff: PackedStringArray = []
	for c in _eight["diff"]:
		diff.append(card_name(String(c)))
	res.append(tx("eight_diff") % [(_eight["tested"] as Array).size(), "、".join(diff) if not diff.is_empty() else tx("none")])
	return res
#endregion


#region layout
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
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	flow.add_child(b)
	return b


func _all_keys() -> Array:
	return [["m", half_keys], ["h", card_keys], ["c", cat_keys], ["i", piece_keys], ["l", slot_keys], ["f", s4_keys],
		["a", do_keys], ["q", confirm_keys], ["y", layout_keys], ["k", act_keys], ["r", route_keys], ["b", a_piece_keys],
		["t", a_slot_keys], ["s", s1_keys], ["w", s2_keys], ["v", reveal_keys], ["x", result_keys], ["o", other_keys]]


## The chips shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in _all_keys():
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func slots_line(held: Array) -> String:
	var parts: PackedStringArray = []
	var picks := K.picks_for(held)
	for p in picks:
		parts.append(tx("slot") % [int(p["slot"]), card_name(String(p["card"]))])
	var i := picks.size()
	while i < K.SLOTS.size():
		parts.append(tx("slot") % [K.SLOTS[i], card_name(K.GENERIC)])
		i += 1
	return " · ".join(parts)


func _cards_group() -> void:
	var held: Array = st["cards"]
	_line_in(_list, tx("g_held"), 17, GOLD)
	var cf := _flow(_list, "Cards")
	for c in K.ALL:
		var cid := c
		card_keys[c] = _chip(cf, card_name(c), held.has(c), func(): toggle_card(cid))
	_line_in(_list, slots_line(practice.held()), 13, DIM)
	if held.has(R.P1):
		_line_in(_list, tx("g_cat") % card_name(R.P1), 15, GOLD)
		var tf := _flow(_list, "Cat")
		for c in R.p1_cats(practice.record["map"]):
			var cc := c
			cat_keys[c] = _chip(tf, cat_name(c), String(st["cat"]) == c, func(): pick_cat(cc))


func _rules_of() -> void:
	for c in K.ALL:
		if practice.holds(c):
			_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	var mf := _flow(_list, "Modes")
	for m in HALVES:
		var mm := m
		half_keys[m] = _chip(mf, tx("mode_" + m), m == half, func(): pick_half(mm))
	_cards_group()
	if half == LOOK:
		_look_list()
	else:
		_appraise_list()
	_line_in(_list, tx("g_routes"), 17, GOLD)
	var rf := _flow(_list, "Routes")
	for r in ROUTE_KEYS:
		var rk := r
		route_keys[r] = _chip(rf, tx("route_" + r), String(st["preset"]) == r, func(): pick_route(rk))
	_rules_of()


func _keys_row() -> void:
	var kf := _flow(_list, "Keys")
	if half == LOOK:
		act_keys["fight"] = _chip(kf, tx("k_fight"), false, fight_now)
	act_keys["next"] = _chip(kf, tx("k_next"), false, next_now)
	act_keys["undo"] = _chip(kf, tx("k_undo"), false, undo)
	act_keys["save"] = _chip(kf, tx("k_save"), false, save_now)
	act_keys["load"] = _chip(kf, tx("k_load"), false, load_saved)


func _look_list() -> void:
	var p := practice
	_line_in(_list, tx("g_pieces") % p.chapter(), 17, GOLD)
	var pf := _flow(_list, "Pieces")
	for row in p.piece_rows():
		var uid := int(row["uid"])
		piece_keys[uid] = _chip(pf, tx("piece") % [uid, item_name(String(row["id"]))], uid == int(st["sel"]), func(): select(uid))
	var sel := int(st["sel"])
	if sel > 0:
		var pc0 := p.piece(sel)
		var legal := R.legal_slots(pc0)
		_line_in(_list, tx("g_slots") % [sel, item_name(String(pc0["id"])), tx("slots_two") if p.holds(R.P2) else tx("slots_one")], 15, GOLD)
		if legal.is_empty():
			_line_in(_list, tx("no_slot_here"), 13, DIM)
		else:
			var lf := _flow(_list, "Slots")
			for i in legal:
				var si := i
				slot_keys[i] = _chip(lf, tx("slot_chip") % [i, roll_text(pc0["rolls"][i])], (st["slots"] as Array).has(i), func(): toggle_slot(si))
		if p.holds(R.S4) and not (st["slots"] as Array).is_empty():
			var ff := _flow(_list, "Floor")
			for i in st["slots"]:
				for c in R.cats_at(String(pc0["id"]), pc0["rolls"], int(i)):
					var si := int(i)
					var cc := c
					var on := int((st["s4"] as Dictionary).get("slot", -1)) == si and String((st["s4"] as Dictionary).get("cat", "")) == c
					s4_keys["%d:%s" % [si, c]] = _chip(ff, tx("s4_chip") % [card_name(R.S4), si, cat_name(c)], on, func(): toggle_s4(si, cc))
		var af := _flow(_list, "Do")
		do_keys["check"] = _chip(af, tx("k_check"), bool(st["pend"]), ask_check)
		if bool(pc0["on"]):
			do_keys["unequip"] = _chip(af, tx("k_off"), false, func(): do_sel("unequip"))
		else:
			do_keys["equip"] = _chip(af, tx("k_on"), false, func(): do_sel("equip"))
		do_keys["process"] = _chip(af, tx("k_process"), false, func(): do_sel("process"))
		if bool(st["pend"]):
			_line_in(_list, tx("g_confirm"), 15, GOLD)
			var qf := _flow(_list, "Confirm")
			_reveal_at = qf
			confirm_keys["yes"] = _chip(qf, tx("k_yes"), false, confirm)
			confirm_keys["no"] = _chip(qf, tx("k_no"), false, cancel)
	_line_in(_list, tx("g_layout"), 15, GOLD)
	var yf := _flow(_list, "Layouts")
	for lay in PC.LAYOUT_KEYS:
		var ll := lay
		layout_keys[lay] = _chip(yf, tx("lay_" + lay), p.layout() == lay, func(): set_layout(ll))
	_keys_row()


func _appraise_list() -> void:
	var p := practice
	var state := p.appraise_state()
	_line_in(_list, a_status(), 17, GOLD)
	if state == A.ST_IDLE:
		_line_in(_list, tx("g_a_pieces"), 15, GOLD)
		var can := A.ready_uids(p.pieces)
		if can.is_empty():
			_line_in(_list, tx("a_none"), 13, DIM)
		else:
			var bf := _flow(_list, "APieces")
			for u in can:
				var uid := u
				a_piece_keys[u] = _chip(bf, tx("piece") % [u, item_name(String(p.piece(u)["id"]))], u == int(st["a_sel"]), func(): pick_a(uid))
		var sel := int(st["a_sel"])
		if sel > 0 and can.has(sel):
			var pc0 := p.piece(sel)
			_line_in(_list, tx("g_a_slots") % [sel, item_name(String(pc0["id"]))], 15, GOLD)
			var tf := _flow(_list, "ASlots")
			for i in R.legal_slots(pc0):
				var si := i
				a_slot_keys[i] = _chip(tf, tx("slot_chip") % [i, roll_text(pc0["rolls"][i])], int(st["a_slot"]) == i, func(): pick_a_slot(si))
			var slot := int(st["a_slot"])
			if slot >= 0:
				if p.holds(R.S1) or p.holds(R.S2):
					_line_in(_list, tx("g_a_cards"), 15, GOLD)
					var cf := _flow(_list, "ACards")
					if p.holds(R.S1):
						for c in R.cats_at(String(pc0["id"]), pc0["rolls"], slot):
							var cc := c
							s1_keys[c] = _chip(cf, tx("s1_chip") % [card_name(R.S1), cat_name(c)], String(st["s1"]) == c, func(): toggle_s1(cc))
					if p.holds(R.S2):
						s2_keys["two"] = _chip(cf, tx("s2_chip") % card_name(R.S2), bool(st["s2"]), toggle_s2)
				var vf := _flow(_list, "Reveal")
				_reveal_at = vf
				reveal_keys["yes"] = _chip(vf, tx("k_reveal"), false, reveal)
				reveal_keys["no"] = _chip(vf, tx("k_no"), false, cancel)
	elif state == A.ST_SHOWN:
		var cur := A.current(p.record)
		var pc0 := p.piece(int(cur["uid"]))
		_line_in(_list, tx("g_results"), 15, GOLD)
		var xf := _flow(_list, "Results")
		_reveal_at = xf
		result_keys[-1] = _chip(xf, tx("k_keep") % roll_text(pc0["rolls"][int(cur["slot"])]), false, func(): take_result(-1))
		var drawn: Array = cur["drawn"]
		for k in drawn.size():
			var kk := k
			result_keys[k] = _chip(xf, tx("k_take") % roll_text(drawn[k]), false, func(): take_result(kk))
	elif state == A.ST_REFUSED:
		_line_in(_list, tx("g_other") % card_name(R.S3), 15, GOLD)
		var of := _flow(_list, "Others")
		_reveal_at = of
		for u in p.others():
			var uid := u
			other_keys["p%d" % u] = _chip(of, tx("piece") % [u, item_name(String(p.piece(u)["id"]))], u == int(st["o_sel"]), func(): pick_other(uid))
		var osel := int(st["o_sel"])
		if osel > 0:
			var opc := p.piece(osel)
			for i in R.legal_slots(opc):
				var si := i
				other_keys["s%d" % i] = _chip(of, tx("slot_chip") % [i, roll_text(opc["rolls"][i])], int(st["o_slot"]) == i, func(): pick_other_slot(si))
		other_keys["go"] = _chip(of, tx("k_other"), false, look_other)
		other_keys["leave"] = _chip(of, tx("k_leave"), false, leave_other)
	_keys_row()


func _section(head: String, rows: Array, ink: Color = INK) -> void:
	_line_in(_right, head, 17, GOLD)
	for s in rows:
		_line_in(_right, String(s), 14, ink)


func _refresh_right() -> void:
	_clear(_right)
	if half == LOOK:
		for s in status_lines():
			_line_in(_right, s, 16, INK)
		if message != "":
			_line_in(_right, message, 16, GOLD)
		var pv := preview_lines()
		if not pv.is_empty():
			_section(tx("g_preview"), pv, GOLD)
		_section(tx("g_piece_rows"), piece_lines())
		var fl := fight_lines()
		if not fl.is_empty():
			_section(tx("g_fight"), fl)
		_section(tx("g_log"), log_lines(), DIM)
		return
	_line_in(_right, a_status(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	var od := odds_lines()
	if not od.is_empty():
		var pc0 := practice.piece(int(st["a_sel"]))
		var slot := int(st["a_slot"])
		_section(tx("g_odds") % [int(st["a_sel"]), item_name(String(pc0["id"])), slot, roll_text(pc0["rolls"][slot])], od, GOLD)
	var sh := shown_lines()
	if not sh.is_empty():
		_section(tx("g_shown"), sh, GOLD)
	var idl := ident_lines()
	if not idl.is_empty():
		_section(tx("g_ident"), idl)
	_section(tx("g_a_rows"), a_row_lines())
	_section(tx("g_eight"), eight_lines(), DIM)


func _refresh() -> void:
	if _list == null or practice == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
	_reveal_at = null
	_refresh_list()
	_refresh_right()
	var now := "%s|%s|%s|%s|%s|%s" % [half, str(st["pend"]), str(st["sel"]), str(st["a_slot"]), practice.appraise_state(), str(st["o_sel"])]
	if now == _seen:
		_reveal_at = null
	_seen = now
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
	else:
		sc.scroll_vertical = _keep_left
#endregion
