## P07-L2-08 scavenger "pick it up on the way back" practice window. Marked "practice only".
## Left: the sample map (the standard pool, a constructed empty pool, a constructed crowded ground) and where its
## pool comes from; the five qual slots, what the next one offers and the class 07P1 is taken with; the cards held;
## a step to a neighbour; a walk of several steps (go on, stop); the practice switches (turn out pockets before the
## next return, stop where something lands, reduced motion, a forced encounter at the next node); the next chapter;
## the rule in three lines.
## Right: the map (gold ring: a walk back looks over it now; dots: looked over; diamond: something lies there); chapter,
## finds this chapter, where you stand, the time; what just happened ("found ..., it lies on the ground"); a choice
## that waits (look again; keep, swap or split a batch) and its keys; a forced encounter and its end key; the ground
## you stand on (a strip, items fall in) with a pick-up key each; the bag with a put-down key each and its move
## weight; the cards' account; why the reached nodes are not looked over; where every found item went; the record.
## Keys: [Start over], [Back]. Nothing is saved. Opened by tools/p07/p07_scavenger_return.gd and tests only.
class_name P07ScavengerReturnWindow
extends Window

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const SAMPLES: Array[String] = [M.LOOP, M.EMPTY, M.CROWDED]
## How many record lines and traced items the right side shows
const LOG_LINES := 8
const TRACE_ROWS := 6

const TEXT := {
	"title": {"zh": "拾荒者 · 回头捡（演练）", "en": "Scavenger · on the way back (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 样图与数值只供演练", "en": "Practice only, does not affect a real run · sample map and numbers for the practice only"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_sample": {"zh": "样图", "en": "Sample"},
	"s_loop": {"zh": "回头捡", "en": "Way back"},
	"s_empty": {"zh": "空池（构造）", "en": "Empty pool (constructed)"},
	"s_crowded": {"zh": "挤满（构造）", "en": "Crowded ground (constructed)"},
	"src": {"zh": "物品池：物品库随机来源减去 %s 的搜索排除（%s）。%s", "en": "Pool: the item base's random sources minus the search exclusions of %s (%s). %s"},
	"src_empty": {"zh": "构造：同一张图，物品池是空的", "en": "Constructed: the same map with an empty pool"},
	"src_crowded": {"zh": "构造：同一张图，每处地上只放得下 %d 件。", "en": "Constructed: the same map, each ground holds %d items. "},
	"pool_cls": {"zh": "%s 白 %d 绿 %d", "en": "%s white %d green %d"},
	"g_slots": {"zh": "五个质变位（明确无信）", "en": "The five qual slots (explicitly faithless)"},
	"slot": {"zh": "%d 级：%s", "en": "Level %d: %s"},
	"slot_free": {"zh": "空", "en": "free"},
	"slots_full": {"zh": "五位都已选", "en": "All five slots are taken"},
	"offer": {"zh": "%d 级可拿：", "en": "Level %d offers:"},
	"prefer_pick": {"zh": "【挑拣】要先定一类：", "en": "Picky needs a class first:"},
	"generic": {"zh": "通用", "en": "Generic"},
	"prefer_as": {"zh": "%s（偏%s）", "en": "%s (%s)"},
	"g_step": {"zh": "走一步", "en": "Take a step"},
	"step_to": {"zh": "→ %d 号", "en": "→ %d"},
	"g_walk": {"zh": "连走到", "en": "Walk to"},
	"walk_to": {"zh": "%d 号", "en": "%d"},
	"k_walk_on": {"zh": "继续连走", "en": "Go on"},
	"k_walk_stop": {"zh": "停下", "en": "Stop"},
	"walk_left": {"zh": "还要走：%s", "en": "Still to walk: %s"},
	"g_switch": {"zh": "演练开关", "en": "Practice switches"},
	"sw_pocket": {"zh": "【翻口袋】下次回访", "en": "Turn Out Pockets next return"},
	"sw_stop": {"zh": "落地就停", "en": "Stop where it lands"},
	"sw_reduced": {"zh": "减少动态", "en": "Reduced motion"},
	"sw_encounter": {"zh": "下一处强制遭遇", "en": "Forced encounter next"},
	"g_chapter": {"zh": "过章", "en": "Chapter"},
	"k_chapter": {"zh": "下一章", "en": "Next chapter"},
	"r_1": {"zh": "本章步行回到到过的普通点，第一次回来会找一找：35% 多找到 1 到 3 件。每章最多找到三次；连走路过的点也算。", "en": "Walking back into a normal node you reached before, the first return this chapter is looked over: 35% to find 1 to 3 more items. At most three finds a chapter; nodes passed on a longer walk count."},
	"r_2": {"zh": "起点、特殊点、等待、原地整理、传送或被推过去都不算回访；本章找过的点不再找，没找到也一样。", "en": "The start, special nodes, waiting, tidying in place, a portal or being pushed are not a return; a node looked over this chapter is not looked over again, found or not."},
	"r_3": {"zh": "找到的东西落在那个点的地上，不进包；站在那里才能捡。下一章换一张图，地上的留在原处。", "en": "What is found lands on that node's ground, not in the bag; pick it up standing there. The next chapter is another map; what lies on the ground stays behind."},
	"legend": {"zh": "金圈：走回去会找一找 · 实心点：找到过 · 小点：没找到 · 菱形：地上有东西 · 方块：特殊点 · 虚线：传送", "en": "Gold ring: a walk back looks over it · dot: found · small dot: nothing · diamond: something lies there · square: special · dashes: portal"},
	"status": {"zh": "第 %d 章 · 本章找到 %d/%d 次 · 站在 %d 号 · 时间 %d", "en": "Chapter %d · finds this chapter %d/%d · at %d · time %d"},
	"g_again": {"zh": "这次没找到", "en": "Nothing this time"},
	"again_line": {"zh": "【再找一遍】：多花 1 时间，马上再找一次（20%）", "en": "Look Again: 1 more time, one more look at once (20%)"},
	"k_again": {"zh": "再找一遍", "en": "Look again"},
	"k_pass": {"zh": "算了", "en": "Leave it"},
	"g_batch": {"zh": "找到了，落地前", "en": "Found, before it lands"},
	"batch_line": {"zh": "%d 号找到：%s", "en": "Found at %d: %s"},
	"swap_line": {"zh": "【换一包】：整批换成%s", "en": "Swap the Lot: the whole batch for %s"},
	"split_line": {"zh": "【拆件】：%s 换成 %s + %s", "en": "Split One: %s for %s + %s"},
	"k_keep": {"zh": "整批留下", "en": "Keep the batch"},
	"k_swap": {"zh": "换成%s", "en": "Swap for %s"},
	"k_split": {"zh": "拆开%s", "en": "Split %s"},
	"g_encounter": {"zh": "遭遇中", "en": "Encounter"},
	"encounter_line": {"zh": "%d 号遇上了一场遭遇。", "en": "An encounter at %d."},
	"k_end_encounter": {"zh": "结束遭遇", "en": "End the encounter"},
	"g_ground": {"zh": "%d 号地上", "en": "Ground at %d"},
	"ground_none": {"zh": "地上什么都没有", "en": "Nothing on the ground"},
	"ground_wait": {"zh": "还有 %d 件等地上腾出地方", "en": "Waiting for room on the ground: %d"},
	"k_pick": {"zh": "#%d 捡起%s", "en": "#%d pick up %s"},
	"g_bag": {"zh": "包里 · 移动计重 %d", "en": "Bag · move weight %d"},
	"g_bag_cut": {"zh": "包里 · 移动计重 %d（【拆零】减 %d）", "en": "Bag · move weight %d (Break It Down -%d)"},
	"bag_none": {"zh": "包是空的", "en": "The bag is empty"},
	"k_put": {"zh": "放下%s", "en": "Put down %s"},
	"g_ledger": {"zh": "牌的账目", "en": "The cards' account"},
	"l_p1": {"zh": "%s：偏%s，这一类机会 ×2", "en": "%s: %s, that class x2"},
	"l_p2": {"zh": "%s：本章没找到 %d 处，存着 %d 份，本章兑了 %d/%d", "en": "%s: misses this chapter %d, stored %d, redeemed this chapter %d/%d"},
	"l_p3": {"zh": "%s：带着 %d 件自己捡的，减重 %d", "en": "%s: own finds carried %d, weight -%d"},
	"l_p4": {"zh": "%s：本章回访 %d 处，开场盾 +%d", "en": "%s: returns this chapter %d, opening shield +%d"},
	"l_used": {"zh": "%s：用过 %d 次", "en": "%s: uses %d"},
	"l_not_held": {"zh": "%s：未持有", "en": "%s: not held"},
	"g_why": {"zh": "走回去不找的点", "en": "Nodes a walk back does not look over"},
	"why_row": {"zh": "%d 号%s：%s", "en": "%d %s: %s"},
	"g_trace": {"zh": "逐件去向", "en": "Where each find went"},
	"trace_row": {"zh": "#%d %s：%s", "en": "#%d %s: %s"},
	"at_found": {"zh": "%d 号找到", "en": "found at %d"},
	"at_ground": {"zh": "%d 号地上", "en": "ground at %d"},
	"at_waiting": {"zh": "%d 号等位置", "en": "waiting at %d"},
	"at_bag": {"zh": "包里", "en": "bag"},
	"at_swapped": {"zh": "换掉", "en": "swapped away"},
	"at_split": {"zh": "拆掉", "en": "split"},
	"at_left": {"zh": "留在第 %d 章 %d 号", "en": "left at %d in chapter %d"},
	"g_log": {"zh": "记录", "en": "Record"},
	"m_step": {"zh": "走到 %d 号，花 %d 时间。", "en": "Walked to %d, time +%d."},
	"m_walk": {"zh": "连走 %s，花 %d 时间。", "en": "Walked %s, time +%d."},
	"m_pocket": {"zh": "【翻口袋】：多花 1 时间。", "en": "Turn Out Pockets: time +1."},
	"m_nothing": {"zh": "%d 号这次没找到什么。", "en": "Nothing found at %d this time."},
	"m_again_nothing": {"zh": "再找一遍也没找到。", "en": "Nothing on the second look either."},
	"m_empty": {"zh": "%d 号已经没什么可捡的了。", "en": "Nothing left to pick up at %d."},
	"m_found": {"zh": "获得了%s，已落在地上。", "en": "Found %s, on the ground now."},
	"m_wait": {"zh": "还有 %d 件等地上腾出地方。", "en": "Waiting for room on the ground: %d."},
	"m_settle": {"zh": "等着的 %d 件落在地上了。", "en": "Landed from the wait: %d."},
	"m_store": {"zh": "【记路】记下一份。", "en": "Mark the Way stores one."},
	"m_store_full": {"zh": "【记路】已经存着一份。", "en": "Mark the Way already holds one."},
	"m_old": {"zh": "【旧地】：之后的战斗开场盾 %d。", "en": "Old Ground: later fights open with %d shield."},
	"m_fight": {"zh": "这里要打一场。", "en": "A fight here."},
	"m_fight_shield": {"zh": "这里要打一场，开场盾 %d。", "en": "A fight here, opening shield %d."},
	"m_chapter": {"zh": "第 %d 章：另一张图。", "en": "Chapter %d: another map."},
	"m_pick": {"zh": "捡起%s。", "en": "Picked up %s."},
	"m_put": {"zh": "放下%s。", "en": "Put down %s."},
	"m_over": {"zh": "遭遇结束。", "en": "The encounter is over."},
	"m_stopped": {"zh": "停在 %d 号，后面的路不走了。", "en": "Stopped at %d; the rest of the walk is dropped."},
	"m_take": {"zh": "%d 级拿了%s。", "en": "Level %d took %s."},
	"m_take_no": {"zh": "不能拿：%s", "en": "Cannot take: %s"},
	"m_refuse": {"zh": "不行：%s", "en": "Not now: %s"},
	"join": {"zh": "、", "en": ", "},
	"sep": {"zh": "", "en": " "},
	"log_open": {"zh": "开始：%s", "en": "Start: %s"},
	"log_take": {"zh": "%d 级：%s", "en": "Level %d: %s"},
	"log_step": {"zh": "%d → %d，时间 %d", "en": "%d → %d, time %d"},
	"log_judge": {"zh": "%d 号找一找（%d%%）", "en": "%d looked over (%d%%)"},
	"log_hit": {"zh": "%d 号找到 %d 件", "en": "%d: %d found"},
	"log_miss": {"zh": "%d 号没找到", "en": "%d: nothing"},
	"log_empty": {"zh": "%d 号空了", "en": "%d: empty"},
	"log_again": {"zh": "%d 号再找一遍", "en": "%d: looked again"},
	"log_land": {"zh": "%d 号落地 %d 件", "en": "%d: %d landed"},
	"log_swap": {"zh": "整批换成 1 件", "en": "The batch swapped for one"},
	"log_split": {"zh": "拆成 2 件", "en": "Split into two"},
	"log_pick": {"zh": "捡起 #%d", "en": "Picked up #%d"},
	"log_put": {"zh": "放下 #%d", "en": "Put down #%d"},
	"log_fight": {"zh": "%d 号开打，开场盾 %d", "en": "Fight at %d, opening shield %d"},
	"log_chapter": {"zh": "第 %d 章", "en": "Chapter %d"},
	"log_over": {"zh": "%d 号遭遇结束", "en": "Encounter at %d over"},
	"log_store": {"zh": "记路存一份", "en": "Mark the Way stored one"},
	"log_redeem": {"zh": "记路兑一件", "en": "Mark the Way gave one"},
	"log_old": {"zh": "旧地 %d 处", "en": "Old Ground %d"},
}

## Card names and one-line rules (07S4 shows as 翻口袋: the font has no glyph for the first word of its design name)
const CARD_TEXT := {
	"07P1": [{"zh": "挑拣", "en": "Picky"}, {"zh": "拿牌时定一类：那一类的机会 ×2，件数和品质照旧", "en": "Take it with a class: that class's weight x2; count and quality as before"}],
	"07P2": [{"zh": "记路", "en": "Mark the Way"}, {"zh": "本章两个不同点回访没找到，存一份：下次找到时多一件白色工料。最多存 1 份，每章兑 2 次", "en": "Nothing at two different returns this chapter stores one: the next find has one more white material. One stored at most, two a chapter"}],
	"07P3": [{"zh": "拆零", "en": "Break It Down"}, {"zh": "自己捡来、还带着的普通物每件移动计重 -1，最低 0，最多 4 件，先减重的", "en": "Own finds still carried weigh 1 less to move, never below 0, at most 4, the heaviest first"}],
	"07P4": [{"zh": "旧地", "en": "Old Ground"}, {"zh": "本章每个不同普通点的首次步行回访：之后的战斗开场盾 +2，最多 6 处，没找到也算", "en": "Each different normal node's first walking return this chapter: +2 opening shield in later fights, up to 6, found or not"}],
	"07S1": [{"zh": "换一包", "en": "Swap the Lot"}, {"zh": "找到后落地前：整批换一件本批最高档的普通工料，两边看过再选，换来的不再换", "en": "Found, before it lands: the whole batch for one common material of its highest tier; see both, then choose; not swapped again"}],
	"07S2": [{"zh": "再找一遍", "en": "Look Again"}, {"zh": "回访没找到时：多花 1 时间马上再找一次，20%，只找这一次", "en": "Nothing at a return: 1 more time, one more look at once, 20%, just once"}],
	"07S3": [{"zh": "拆件", "en": "Split One"}, {"zh": "找到后落地前：一件绿色换同类白色两件，两件卖价合计不超过原物；与换一包二选一", "en": "Found, before it lands: one green for two whites of its class, sold together for no more; either this or Swap the Lot"}],
	"07S4": [{"zh": "翻口袋", "en": "Turn Out Pockets"}, {"zh": "回访前打开：多花 1 时间，这次的机会 35% → 50%；本章找满三次后不能用", "en": "Before a return: 1 more time, 35% → 50% this once; not after three finds this chapter"}],
}

const CLASS_TEXT := {
	"craft": {"zh": "工料", "en": "materials"},
	"food": {"zh": "食材", "en": "ingredients"},
	"remedy": {"zh": "药品", "en": "remedies"},
	"ore": {"zh": "矿物", "en": "minerals"},
}

const WHY_TEXT := {
	"start": {"zh": "起点", "en": "the start"},
	"first": {"zh": "还没去过", "en": "not reached before"},
	"not_walk": {"zh": "传送或被推过去不算", "en": "a portal or a push does not count"},
	"special": {"zh": "特殊点", "en": "a special node"},
	"judged": {"zh": "本章找过了", "en": "looked over this chapter"},
	"full": {"zh": "本章已找到三次", "en": "three finds this chapter"},
	"no_road": {"zh": "那边没有能走的路", "en": "no road leads there"},
	"pending": {"zh": "先把眼前的事定下来", "en": "settle what waits first"},
	"held": {"zh": "遭遇还没结束", "en": "the encounter is not over"},
	"no_pending": {"zh": "没有等着定的事", "en": "nothing waits"},
	"not_held": {"zh": "没有这张牌", "en": "that card is not held"},
	"no_swap": {"zh": "这一档没有可换的工料", "en": "no material of that tier to swap for"},
	"no_split": {"zh": "这件拆不了", "en": "this one cannot be split"},
	"not_here": {"zh": "东西不在脚下", "en": "it is not where you stand"},
	"not_carried": {"zh": "包里没有", "en": "not in the bag"},
	"no_room": {"zh": "地上放不下", "en": "no room on the ground"},
	"no_walk": {"zh": "没有要继续的路", "en": "no walk to go on with"},
	"not_faithless": {"zh": "奉神时质变位不给角色牌", "en": "with a god the slots give no character cards"},
	"no_slot": {"zh": "五个质变位都用了", "en": "all five slots are taken"},
	"taken": {"zh": "已经拿过", "en": "taken already"},
	"unknown": {"zh": "没有这张牌", "en": "no such card"},
	"prefer": {"zh": "先定一类", "en": "pick a class first"},
}

var practice: P07ScavengerReturnPractice = null
var sample := M.LOOP
## The practice seed a sample starts with (the tool and the tests set it before a restart)
var seed_base := P.SEED
var message := ""
## The class 07P1 is taken with
var prefer := R.C_CRAFT
var stop_on_land := true
var reduced := false
var force_next := false
## Keys, for the tool and the tests
var sample_keys := {}
var card_keys := {}
var prefer_keys := {}
var step_keys := {}
var walk_keys := {}
var switch_keys := {}
var choice_keys := {}
var pick_keys := {}
var put_keys := {}
var chapter_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var map_view: P07ScavengerReturnMap = null
var ground_view: P07ScavengerReturnGround = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
## What landed with the last action ([{uid, delay, fall}]), for the ground strip
var _landed: Array = []
## What a return under a forced encounter turned up, said once the encounter is over
var _deferred: Array = []
## The record lines about a return's find, held back while its encounter lasts
const FIND_ACTS: Array[String] = ["judge", "miss", "empty", "store", "store_full", "hit", "redeem"]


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


static func class_name_of(c: String) -> String:
	return UiText.pick(CLASS_TEXT[c], c) if CLASS_TEXT.has(c) else c


## The number a found item shows (the strip, the keys, the trace)
static func serial(uid: int) -> int:
	return uid - P.UID_BASE + 1


static func item_name(id: String) -> String:
	var def := M.items().get_def(StringName(id))
	return Names.of(def) if def != null else id


static func open(host: Node, at: String = M.LOOP) -> P07ScavengerReturnWindow:
	if host == null:
		return null
	var w := P07ScavengerReturnWindow.new()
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
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Ground", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	pick_sample(at, [])
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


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
## A sample, with [param cards] taken at the slots in order ({card, prefer} for 07P1)
func pick_sample(s: String, cards: Array = []) -> void:
	if _closed:
		return
	sample = s if SAMPLES.has(s) else M.LOOP
	practice = P.open(sample, cards, {"reduced": reduced, "seed": seed_base})
	message = ""
	_deferred = []
	force_next = false
	_landed = []
	_refresh()
	_keep_left = 0
	_anchor = sample_keys.get(sample, null)


## The cards taken so far, generic picks included, with 07P1's class (to carry them to another sample)
func taken() -> Array:
	var out: Array = []
	for pk in practice.picks:
		out.append(pk.duplicate())
	return out


func take_card(c: String) -> String:
	if _closed:
		return ""
	var at := K.next_slot(practice.picks)
	var why := practice.take(c, prefer if c == K.P1 else "")
	message = tx("m_take") % [at, _card_with(c)] if why == "" else tx("m_take_no") % why_text(why)
	_landed = []
	_refresh()
	_anchor = card_keys.get(c, null)
	return why


func _card_with(c: String) -> String:
	return tx("prefer_as") % [card_name(c), class_name_of(prefer)] if c == K.P1 else card_name(c)


func set_prefer(c: String) -> void:
	if _closed or not R.CLASSES.has(c):
		return
	prefer = c
	_refresh()
	_anchor = prefer_keys.get(c, null)


## Run [param act] on the practice and say what happened from the record lines it wrote
func _act(act: Callable) -> Variant:
	var n0 := (practice.record["log"] as Array).size()
	var r: Variant = act.call()
	var lines: Array = (practice.record["log"] as Array).slice(n0)
	var at := held_at()
	if at >= 0:
		var shown: Array = []
		for line in lines:
			if FIND_ACTS.has(String(line["act"])) and int(line.get("id", -1)) == at:
				_deferred.append(line)
			else:
				shown.append(line)
		lines = shown
	elif not _deferred.is_empty():
		lines.append_array(_deferred)
		_deferred = []
	var why := String(r.get("why", "")) if r is Dictionary else String(r)
	message = tx("m_refuse") % why_text(why) if why != "" else message_of(lines)
	_landed = landed_of(lines)
	_refresh()
	return r


func step(id: int) -> Dictionary:
	if _closed:
		return {}
	if force_next and practice.busy_why() == "" and String(practice.look(id)["why"]) == "":
		practice.set_encounter(id)
		force_next = false
	return _act(func() -> Dictionary: return practice.step_to(id))


func walk(to: int) -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.walk_to(to, stop_on_land))


func walk_on() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.walk_on())


func stop_walk() -> void:
	if _closed:
		return
	_act(func() -> String: return "" if practice.stop_walk() else P.X_NO_WALK)


func again() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.again())


func pass_again() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.pass_again())


func keep_batch() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.keep_batch())


func swap_batch() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.swap_batch())


func split(uid: int) -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.split_item(uid))


func end_encounter() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.end_encounter())


func pick(uid: int) -> String:
	if _closed:
		return ""
	return String(_act(func() -> String: return practice.pick(uid)))


func put(uid: int) -> String:
	if _closed:
		return ""
	return String(_act(func() -> String: return practice.put(uid)))


func toggle_pocket() -> String:
	if _closed:
		return ""
	var why := practice.arm_pocket(not bool(practice.record["pocket"]))
	message = tx("m_refuse") % why_text(why) if why != "" else ""
	_landed = []
	_refresh()
	_anchor = switch_keys.get("pocket", null)
	return why


func toggle_stop() -> void:
	if _closed:
		return
	stop_on_land = not stop_on_land
	_refresh()
	_anchor = switch_keys.get("stop", null)


func toggle_reduced() -> void:
	if _closed:
		return
	reduced = not reduced
	practice.reduced = reduced
	_refresh()
	_anchor = switch_keys.get("reduced", null)


func toggle_encounter() -> void:
	if _closed:
		return
	force_next = not force_next
	_refresh()
	_anchor = switch_keys.get("encounter", null)


func next_chapter() -> Dictionary:
	if _closed:
		return {}
	return _act(func() -> Dictionary: return practice.next_chapter())


func restart() -> void:
	if _closed:
		return
	pick_sample(sample, [])


func close_window() -> void:
	if _closed:
		return
	_closed = true
	practice = null
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed


## The node a forced encounter holds you at (-1 = none): what was found there is not shown yet
func held_at() -> int:
	if practice == null or not practice.travel().is_holding():
		return -1
	return int((practice.travel().held["intent"] as MoveIntent).to_id)
#endregion


#region texts
func _name_of_uid(u: int) -> String:
	var row: Dictionary = (practice.record["trace"] as Dictionary).get(str(u), {})
	return item_name(String(row.get("id", ""))) if not row.is_empty() else "#%d" % u


## The short note for the record lines one action wrote
func message_of(lines: Array) -> String:
	var parts: Array = []
	var steps: Array = []
	var time := 0
	for line in lines:
		if String(line["act"]) == "step":
			steps.append(int(line["to"]))
			time += int(line["time"])
	if steps.size() == 1:
		parts.append(tx("m_step") % [steps[0], time])
	elif steps.size() > 1:
		parts.append(tx("m_walk") % [" → ".join(PackedStringArray(steps.map(func(x: int) -> String: return str(x)))), time])
	for line in lines:
		match String(line["act"]):
			"judge":
				if bool(line["pocket"]):
					parts.append(tx("m_pocket"))
				if not bool(line["hit"]):
					parts.append(tx("m_nothing") % int(line["id"]))
			"again":
				if not bool(line["hit"]):
					parts.append(tx("m_again_nothing"))
			"empty":
				parts.append(tx("m_empty") % int(line["id"]))
			"land":
				var b := practice.batch(int(line["batch"]))
				var names: Array = []
				for row in b.get("landed", []):
					names.append(_name_of_uid(int(row["uid"])))
				if not names.is_empty():
					parts.append(tx("m_found") % tx("join").join(PackedStringArray(names)))
				var waiting := (b["uids"] as Array).size() - names.size()
				if waiting > 0:
					parts.append(tx("m_wait") % waiting)
			"settle":
				parts.append(tx("m_settle") % int(line["landed"]))
			"store":
				parts.append(tx("m_store"))
			"store_full":
				parts.append(tx("m_store_full"))
			"old_ground":
				parts.append(tx("m_old") % int(line["shield"]))
			"fight":
				parts.append(tx("m_fight_shield") % int(line["shield"]) if int(line["shield"]) > 0 else tx("m_fight"))
			"chapter":
				parts.append(tx("m_chapter") % int(line["chapter"]))
			"pick":
				parts.append(tx("m_pick") % _name_of_uid(int(line["uid"])))
			"put":
				parts.append(tx("m_put") % _name_of_uid(int(line["uid"])))
			"encounter_over":
				parts.append(tx("m_over"))
			"walk_stop":
				parts.append(tx("m_stopped") % int(line["at"]))
	return tx("sep").join(PackedStringArray(parts))


## What landed with these record lines ([{uid, delay, fall}])
func landed_of(lines: Array) -> Array:
	var out: Array = []
	for line in lines:
		if String(line["act"]) == "land":
			out.append_array(practice.batch(int(line["batch"])).get("landed", []))
	return out


func source_line() -> String:
	if sample == M.EMPTY:
		return tx("src_empty")
	var parts: Array = []
	for c in R.CLASSES:
		parts.append(tx("pool_cls") % [class_name_of(c), (practice.pool[c][0] as Array).size(), (practice.pool[c][1] as Array).size()])
	var head := tx("src_crowded") % practice.ground_cap if sample == M.CROWDED else ""
	return head + tx("src") % [M.SOURCE_FILE % M.SOURCE, ", ".join(PackedStringArray(M.exclude_tags())), " · ".join(PackedStringArray(parts))]


func slots_line() -> String:
	var parts: Array = []
	for i in K.SLOTS.size():
		var lv := K.SLOTS[i]
		var label := tx("slot_free")
		if i < practice.picks.size():
			var pk: Dictionary = practice.picks[i]
			label = tx("prefer_as") % [card_name(K.P1), class_name_of(String(pk["prefer"]))] if String(pk["card"]) == K.P1 else card_name(String(pk["card"]))
		parts.append(tx("slot") % [lv, label])
	return " · ".join(parts)


func status_line() -> String:
	var at := held_at()
	var hidden := 1 if at >= 0 and String(practice.judged_of(at).get("result", "")) == "hit" else 0
	return tx("status") % [practice.chapter(), practice.hits() - hidden, R.MAX_HITS, practice.here(), practice.clock()]


func ledger_lines() -> Array:
	var out: Array = []
	var p := practice
	var c := str(p.chapter())
	out.append(tx("l_p1") % [card_name(K.P1), class_name_of(p.prefer())] if p.holds(K.P1) else tx("l_not_held") % card_name(K.P1))
	if p.holds(K.P2):
		var p2: Dictionary = p.record["p2"]
		out.append(tx("l_p2") % [card_name(K.P2), ((p.record["misses"] as Dictionary).get(c, []) as Array).size(), int(p2["stored"]),
			int((p2["redeemed"] as Dictionary).get(c, 0)), int(R.NUMBERS["p2_redeem"])])
	else:
		out.append(tx("l_not_held") % card_name(K.P2))
	if p.holds(K.P3):
		var cut := 0
		for u in p.cuts():
			cut += int(p.cuts()[u])
		out.append(tx("l_p3") % [card_name(K.P3), p.own_carried().size(), cut])
	else:
		out.append(tx("l_not_held") % card_name(K.P3))
	if p.holds(K.P4):
		out.append(tx("l_p4") % [card_name(K.P4), ((p.record["p4"] as Dictionary).get(c, []) as Array).size(), p.shield_now()])
	else:
		out.append(tx("l_not_held") % card_name(K.P4))
	var used := {K.S1: 0, K.S2: 0, K.S3: 0, K.S4: 0}
	for line in p.record["log"]:
		match String(line["act"]):
			"swap":
				used[K.S1] += 1
			"again":
				used[K.S2] += 1
			"split":
				used[K.S3] += 1
			"judge":
				if bool(line["pocket"]):
					used[K.S4] += 1
	for s in K.SPECIALS:
		out.append(tx("l_used") % [card_name(s), int(used[s])] if p.holds(s) else tx("l_not_held") % card_name(s))
	return out


## Why the reached nodes (and the special ones) are not looked over on a walk back now
func why_lines() -> Array:
	var out: Array = []
	var g := practice.graph()
	for id in g.node_ids():
		var why := P07ScavengerReturnMap.judge_now(practice, id)
		if why == R.J_OK or why == R.J_FIRST:
			continue
		out.append(tx("why_row") % [id, NodeText.label_of(g.get_node(id).type), why_text(why)])
	return out


static func at_text(at: String) -> String:
	var bits := at.split(":")
	match bits[0]:
		"found":
			return tx("at_found") % int(bits[1])
		"ground":
			return tx("at_ground") % int(bits[1])
		"waiting":
			return tx("at_waiting") % int(bits[1])
		"bag":
			return tx("at_bag")
		"gone":
			return tx("at_swapped") if bits[1] == "swapped" else tx("at_split")
		"left":
			return tx("at_left") % [int(bits[1]), int(bits[2])] if UiText.lang != "en" else tx("at_left") % [int(bits[2]), int(bits[1])]
	return at


## The last found items and the way each went
func trace_lines() -> Array:
	var rows: Array = (practice.record["trace"] as Dictionary).values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var out: Array = []
	for row in rows.slice(maxi(0, rows.size() - TRACE_ROWS)):
		var path: Array = (row["path"] as Array).map(func(x: String) -> String: return at_text(x))
		out.append(tx("trace_row") % [serial(int(row["uid"])), item_name(String(row["id"])), " → ".join(PackedStringArray(path))])
	return out


static func log_text(line: Dictionary) -> String:
	match String(line.get("act", "")):
		"open":
			return tx("log_open") % String(line.get("map", ""))
		"take":
			return tx("log_take") % [int(line["slot"]), card_name(String(line["card"]))]
		"step":
			return tx("log_step") % [int(line["from"]), int(line["to"]), int(line["time"])]
		"judge":
			return tx("log_judge") % [int(line["id"]), roundi(float(line["chance"]) * 100.0)]
		"hit":
			return tx("log_hit") % [int(line["id"]), (line["uids"] as Array).size()]
		"miss":
			return tx("log_miss") % int(line["id"])
		"empty":
			return tx("log_empty") % int(line["id"])
		"again":
			return tx("log_again") % int(line["id"])
		"land":
			return tx("log_land") % [int(line["node"]), int(line["landed"])]
		"swap":
			return tx("log_swap")
		"split":
			return tx("log_split")
		"pick":
			return tx("log_pick") % serial(int(line["uid"]))
		"put":
			return tx("log_put") % serial(int(line["uid"]))
		"fight":
			return tx("log_fight") % [int(line["id"]), int(line["shield"])]
		"chapter":
			return tx("log_chapter") % int(line["chapter"])
		"encounter_over":
			return tx("log_over") % int(line["id"])
		"store":
			return tx("log_store")
		"redeem":
			return tx("log_redeem")
		"old_ground":
			return tx("log_old") % int(line["points"])
	return ""


func log_lines() -> Array:
	var out: Array = []
	for line in practice.record["log"]:
		var s := log_text(line)
		if s != "":
			out.append(s)
	return out.slice(maxi(0, out.size() - LOG_LINES))


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var out: Array = []
	if box == null:
		return ""
	for n in box.find_children("*", "", true, false):
		if n is Label:
			out.append((n as Label).text)
		elif n is Button:
			out.append((n as Button).text)
	return "\n".join(out)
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
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)     # wide enough for the regular face it draws unpressed, not only the bold
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	flow.add_child(b)
	return b


## The chips shown now, by group letter and key
func chips() -> Dictionary:
	var out := {}
	for pair in [["s", sample_keys], ["c", card_keys], ["f", prefer_keys], ["w", step_keys], ["k", walk_keys], ["o", switch_keys],
			["p", choice_keys], ["g", pick_keys], ["b", put_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				out[String(pair[0]) + str(k)] = b
	if is_instance_valid(chapter_key):
		out["chapter"] = chapter_key
	return out


func _refresh_list() -> void:
	_clear(_list)
	for d in [sample_keys, card_keys, prefer_keys, step_keys, walk_keys, switch_keys]:
		d.clear()
	chapter_key = null
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in SAMPLES:
		var at := s
		sample_keys[s] = _chip(samples, tx("s_" + s), s == sample, func(): pick_sample(at, taken()))
	_line_in(_list, source_line(), 14, DIM)
	_line_in(_list, tx("g_slots"), 17, GOLD)
	_line_in(_list, slots_line(), 14, INK)
	var next := K.next_slot(practice.picks)
	if next < 0:
		_line_in(_list, tx("slots_full"), 14, DIM)
	else:
		var offer := K.offer(practice.picks, practice.faithless)
		if offer.has(K.P1):
			_line_in(_list, tx("prefer_pick"), 14, DIM)
			var pf := _flow(_list, "Prefer")
			for c in R.CLASSES:
				var cls := c
				prefer_keys[c] = _chip(pf, class_name_of(c), c == prefer, func(): set_prefer(cls))
		_line_in(_list, tx("offer") % next, 14, DIM)
		var of := _flow(_list, "Offer")
		for c in offer:
			var cid := c
			card_keys[c] = _chip(of, _card_with(c), false, func(): take_card(cid))
	for c in practice.held():
		_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)
	_line_in(_list, tx("g_step"), 17, GOLD)
	var steps := _flow(_list, "Steps")
	for n in practice.travel().available_moves():
		var to := n
		step_keys[n] = _chip(steps, tx("step_to") % n, false, func(): step(to))
	var far: Array = []
	for id in practice.graph().node_ids():
		if not step_keys.has(id) and practice.walk_path(id).size() >= 2:
			far.append(id)
	if not far.is_empty() or practice.walking():
		_line_in(_list, tx("g_walk"), 17, GOLD)
		var wf := _flow(_list, "Walk")
		for id in far:
			var to := int(id)
			walk_keys[to] = _chip(wf, tx("walk_to") % to, false, func(): walk(to))
		if practice.walking():
			walk_keys["on"] = _chip(wf, tx("k_walk_on"), false, walk_on)
			walk_keys["stop"] = _chip(wf, tx("k_walk_stop"), false, stop_walk)
			var left: Array = (practice.record["walk"]["route"] as Array).map(func(x: int) -> String: return str(x))
			_line_in(_list, tx("walk_left") % " → ".join(PackedStringArray(left)), 14, DIM)
	_line_in(_list, tx("g_switch"), 17, GOLD)
	var sw := _flow(_list, "Switches")
	if practice.holds(K.S4):
		switch_keys["pocket"] = _chip(sw, tx("sw_pocket"), bool(practice.record["pocket"]), toggle_pocket)
	switch_keys["stop"] = _chip(sw, tx("sw_stop"), stop_on_land, toggle_stop)
	switch_keys["reduced"] = _chip(sw, tx("sw_reduced"), reduced, toggle_reduced)
	switch_keys["encounter"] = _chip(sw, tx("sw_encounter"), force_next, toggle_encounter)
	_line_in(_list, tx("g_chapter"), 17, GOLD)
	var ch := _flow(_list, "Chapter")
	chapter_key = _chip(ch, tx("k_chapter"), false, next_chapter)
	for k in ["r_1", "r_2", "r_3"]:
		_line_in(_list, tx(k), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	for d in [choice_keys, pick_keys, put_keys]:
		d.clear()
	map_view = P07ScavengerReturnMap.new()
	_right.add_child(map_view)
	map_view.show_practice(practice)
	_line_in(_right, tx("legend"), 13, DIM)
	_line_in(_right, status_line(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	var pend := practice.pending()
	match String(pend.get("kind", "")):
		"again":
			_line_in(_right, tx("g_again"), 17, GOLD)
			_line_in(_right, tx("again_line"), 15, INK)
			var keys := _flow(_right, "Choice")
			choice_keys["again"] = _chip(keys, tx("k_again"), false, again)
			choice_keys["pass"] = _chip(keys, tx("k_pass"), false, pass_again)
		"batch":
			var n := int(pend["batch"])
			var b := practice.batch(n)
			var names: Array = (b["uids"] as Array).map(func(u: int) -> String: return _name_of_uid(u))
			_line_in(_right, tx("g_batch"), 17, GOLD)
			_line_in(_right, tx("batch_line") % [int(b["node"]), tx("join").join(PackedStringArray(names))], 15, INK)
			var swap_id := practice.swap_offer(n) if practice.holds(K.S1) else ""
			var offers := practice.split_offers(n) if practice.holds(K.S3) else {}
			if swap_id != "":
				_line_in(_right, tx("swap_line") % item_name(swap_id), 15, INK)
			for u in offers:
				_line_in(_right, tx("split_line") % [_name_of_uid(int(u)), item_name(String(offers[u][0])), item_name(String(offers[u][1]))], 15, INK)
			var keys := _flow(_right, "Choice")
			choice_keys["keep"] = _chip(keys, tx("k_keep"), false, keep_batch)
			if swap_id != "":
				choice_keys["swap"] = _chip(keys, tx("k_swap") % item_name(swap_id), false, swap_batch)
			for u in offers:
				var uid := int(u)
				choice_keys[uid] = _chip(keys, tx("k_split") % _name_of_uid(uid), false, func(): split(uid))
	if practice.travel().is_holding() and pend.is_empty():
		_line_in(_right, tx("g_encounter"), 17, GOLD)
		_line_in(_right, tx("encounter_line") % int((practice.travel().held["intent"] as MoveIntent).to_id), 15, INK)
		var ek := _flow(_right, "Encounter")
		choice_keys["end"] = _chip(ek, tx("k_end_encounter"), false, end_encounter)
	var here := practice.here()
	var g := practice.ground_of(here)
	_line_in(_right, tx("g_ground") % here, 17, GOLD)
	var order: Array = g.items().map(func(i: ItemInstance) -> int: return i.uid)
	ground_view = P07ScavengerReturnGround.new()
	_right.add_child(ground_view)
	ground_view.show_ground(practice, _landed.filter(func(r: Dictionary) -> bool: return g.has_item(int(r["uid"]))))
	if order.is_empty():
		_line_in(_right, tx("ground_none"), 14, DIM)
	else:
		var pf := _flow(_right, "Pick")
		for x in order:
			var u := int(x)
			pick_keys[u] = _chip(pf, tx("k_pick") % [serial(u), _name_of_uid(u)], false, func(): pick(u))
	var waiting: Array = (practice.record["waiting"] as Dictionary).get(str(here), [])
	if not waiting.is_empty():
		_line_in(_right, tx("ground_wait") % waiting.size(), 14, INK)
	var cut := 0
	for u in practice.cuts():
		cut += int(practice.cuts()[u])
	_line_in(_right, tx("g_bag_cut") % [practice.move_weight(), cut] if cut > 0 else tx("g_bag") % practice.move_weight(), 17, GOLD)
	if practice.bag.item_count() == 0:
		_line_in(_right, tx("bag_none"), 14, DIM)
	else:
		var bf := _flow(_right, "Bag")
		for inst in practice.bag.items():
			var u := (inst as ItemInstance).uid
			put_keys[u] = _chip(bf, tx("k_put") % _name_of_uid(u), false, func(): put(u))
	if held_at() >= 0:
		return     # the account, the reasons, the trace and the record wait for the encounter to end
	_line_in(_right, tx("g_ledger"), 17, GOLD)
	for s in ledger_lines():
		_line_in(_right, s, 14, INK)
	var why := why_lines()
	if not why.is_empty():
		_line_in(_right, tx("g_why"), 17, GOLD)
		for s in why:
			_line_in(_right, s, 14, DIM)
	var traced := trace_lines()
	if not traced.is_empty():
		_line_in(_right, tx("g_trace"), 17, GOLD)
		for s in traced:
			_line_in(_right, s, 14, INK)
	_line_in(_right, tx("g_log"), 17, GOLD)
	for s in log_lines():
		_line_in(_right, s, 14, DIM)


func _refresh() -> void:
	if _list == null or practice == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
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
	if is_instance_valid(_anchor) and _anchor.is_inside_tree():
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
