## P07-L2-10 Brutus's load practice window. Marked "practice only".
## Two halves (chips at the top):
## Travel (A1). Left: the sample map, the capacity (Brutus's real 64 or the card's constructed 100), the cards held at
## the five qual slots, the goods carried (press: put it down here) and on the ground here (press: pick it up), the
## moves to the neighbours (with 03S1 / 03S2 asked for the next move), wait, next chapter, undo, save and read back,
## the two sample routes with no card / held / used. Right: where you are, time, gold, weight against the capacity and
## the hard cap, 03P1's shield if a fight began now, 03P2's count and store, each neighbour's bill, the two routes
## compared, the record.
## Keep (A2). Left: the scene (a real Brutus with real goods against a constructed foe), the cards held, 03S4's good,
## 03P3's layers, a sample run of fights with 03S3 booked or not. Right: the fight's result, the plan before it, the
## same fight with no card, each hit taken (block, opening shield, armour), the block layer, 03P3's line, the run of
## fights, the eight ids with no card / held but unused / used.
## Keys: [Start over], [Back]. Nothing is saved outside the window. Opened by tools/p07/p07_brutus_load.gd and tests.
class_name P07BrutusLoadWindow
extends Window

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const MAX_HELD := 5
const LOG_SHOWN := 14
const HITS_SHOWN := 10

const ROAD := "road"
const KEEP := "keep"
const HALVES: Array[String] = [ROAD, KEEP]

const TEXT := {
	"title": {"zh": "布鲁图斯 · 轻装与压仓（演练）", "en": "Brutus · travel light or keep the load (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 地图、对手、硬上限与标了构造的数值只供演练", "en": "Practice only, not a real run · map, foe, hard cap and constructed numbers are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"mode_road": {"zh": "赶路（A1）", "en": "Travel (A1)"},
	"mode_keep": {"zh": "留货（A2）", "en": "Keep (A2)"},
	"g_cap": {"zh": "负重上限", "en": "Capacity"},
	"cap_brutus": {"zh": "布鲁图斯 %d", "en": "Brutus %d"},
	"cap_card": {"zh": "卡面样本 %d（构造）", "en": "Card sample %d (constructed)"},
	"g_held": {"zh": "持牌（明确无信，五个质变位，每位一张）", "en": "Cards held (explicitly faithless, five qual slots, one each)"},
	"slot": {"zh": "%d 级 %s", "en": "Lv %d %s"},
	"generic": {"zh": "通用", "en": "Generic"},
	"m_full": {"zh": "五个质变位都满了，先放下一张", "en": "All five slots are taken; drop a card first"},
	"g_carry": {"zh": "背着（点一下放在脚下）", "en": "Carried (press to put it down here)"},
	"g_ground": {"zh": "脚下（点一下捡起）", "en": "On the ground here (press to pick it up)"},
	"ground_none": {"zh": "脚下没有东西", "en": "Nothing on the ground here"},
	"good": {"zh": "%s %d", "en": "%s %d"},
	"g_move": {"zh": "走一步", "en": "Move"},
	"move": {"zh": "→ %d %s", "en": "→ %d %s"},
	"ask": {"zh": "下一步用%s", "en": "Next move: %s"},
	"k_wait": {"zh": "原地等 1", "en": "Wait 1"},
	"k_chapter": {"zh": "下一章", "en": "Next chapter"},
	"k_undo": {"zh": "撤回一步", "en": "Undo"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读回", "en": "Read back"},
	"g_routes": {"zh": "样本路线（同一组货，可放下再捡回）", "en": "Sample routes (the same goods, put down and picked up again)"},
	"route": {"zh": "%s · %s", "en": "%s · %s"},
	"route_carry": {"zh": "带货直走", "en": "Carry it all"},
	"route_light": {"zh": "先卸再回取", "en": "Drop, loop, pick up"},
	"var_none": {"zh": "不持牌", "en": "no card"},
	"var_hold": {"zh": "持牌不用", "en": "held, unused"},
	"var_use": {"zh": "持牌使用", "en": "held, used"},
	"legend": {"zh": "金圈：这一步走得了 · 金点：轻装首次到达已计 · 菱形：地上的货 · 虚线：传送门 · 路上数字：基础耗时", "en": "Gold ring: this move can be made · gold dot: a light first arrival counted · diamond: goods on the ground · dashed: portal · number on a road: base time"},
	"status_road": {"zh": "第 %d 章 · 在 %d %s · 用时 %d · 金 %d · 负重 %d / %d（%s）· 硬上限 %d", "en": "Chapter %d · at %d %s · time %d · gold %d · weight %d / %d (%s) · hard cap %d"},
	"shield_now": {"zh": "若此刻开战：%s 开场盾 %d", "en": "If a fight began now: %s opening shield %d"},
	"p2_line": {"zh": "%s 计数 %d / 3 · 存次 %d · 本章已兑现 %d / 3", "en": "%s count %d / 3 · stored %d · cashed this chapter %d / 3"},
	"g_next": {"zh": "下一步的账单", "en": "The next move's bill"},
	"bill": {"zh": "→ %d %s：用时 %d（无牌 %d）· 花金 %d", "en": "→ %d %s: time %d (no card %d) · gold %d"},
	"bill_no": {"zh": "→ %d %s：走不了，%s", "en": "→ %d %s: cannot go, %s"},
	"b_extra": {"zh": "超重附加 %d", "en": "overweight extra %d"},
	"b_s1": {"zh": "%s 抵 %d", "en": "%s takes off %d"},
	"b_s2": {"zh": "%s 减 %d", "en": "%s takes off %d"},
	"b_p2": {"zh": "%s 兑现减 %d", "en": "%s cashed, -%d"},
	"b_p2_no": {"zh": "存次这一步不兑现：%s", "en": "the store is not cashed on this move: %s"},
	"b_portal": {"zh": "传送", "en": "portal"},
	"g_cmp": {"zh": "两条路线对照", "en": "The two routes compared"},
	"cmp_row": {"zh": "%s：用时 %d（无牌同走 %d）· 花金 %d · 最重 %d / 硬上限 %d · 开战时开场盾 %s · 存次得 %d 用 %d", "en": "%s: time %d (same moves, no card %d) · gold %d · heaviest %d / hard cap %d · opening shield at the fights %s · stores got %d used %d"},
	"g_log": {"zh": "记录", "en": "Record"},
	"l_open": {"zh": "开始：负重 %d / %d", "en": "Start: weight %d / %d"},
	"l_take": {"zh": "%d 级拿了%s", "en": "Lv %d: took %s"},
	"l_drop": {"zh": "在 %d 放下 %s，负重 %d", "en": "At %d put down %s, weight %d"},
	"l_pick": {"zh": "在 %d 捡起 %s，负重 %d", "en": "At %d picked up %s, weight %d"},
	"l_step": {"zh": "%d → %d：用时 %d（无牌 %d）· 花金 %d%s", "en": "%d → %d: time %d (no card %d) · gold %d%s"},
	"l_count": {"zh": " · 轻装首次到达计 1", "en": " · light first arrival counted"},
	"l_store": {"zh": " · 存下 1 次", "en": " · one stored"},
	"l_cash": {"zh": " · 兑现存次", "en": " · store cashed"},
	"l_refused": {"zh": "去 %d 没走成：%s", "en": "Did not go to %d: %s"},
	"l_wait": {"zh": "在 %d 等了 %d", "en": "At %d waited %d"},
	"l_chapter": {"zh": "进入第 %d 章：地上留下 %d 件 · 存次 %d · 计数 %d", "en": "Chapter %d: %d left on the ground · stored %d · count %d"},
	"l_fight": {"zh": "%d 开战：负重 %d · 开场盾 %d", "en": "Fight at %d: weight %d · opening shield %d"},
	"m_saved": {"zh": "已存档：第 %d 章，在 %d，用时 %d", "en": "Saved: chapter %d, at %d, time %d"},
	"m_loaded": {"zh": "读回：地点、用时、金、存次、计数与记录都和存档时一样", "en": "Read back: place, time, gold, store, count and record as they were saved"},
	"m_load_bad": {"zh": "读回与存档时不一致", "en": "The read-back copy differs from the save"},
	"m_no_save": {"zh": "还没有存档", "en": "Nothing saved yet"},
	"m_nothing": {"zh": "没有可撤回的一步", "en": "Nothing to undo"},
	"m_moved": {"zh": "到了 %d：用时 %d · 花金 %d", "en": "At %d: time %d · gold %d"},
	"g_scene": {"zh": "场景（真实布鲁图斯与真实货物，对手为构造）", "en": "Scene (the real Brutus and real goods, a constructed foe)"},
	"g_kit": {"zh": "背着的货：负重 %d / %d", "en": "Goods carried: weight %d / %d"},
	"kit_row": {"zh": "%s 重 %d · %d 格%s", "en": "%s weight %d · %d cells%s"},
	"kit_fight": {"zh": "（参战）", "en": " (fights)"},
	"g_s4": {"zh": "%s 选一件货", "en": "%s: a good"},
	"k_unset": {"zh": "不指定", "en": "None"},
	"g_layers": {"zh": "%s 已有层数", "en": "%s layers so far"},
	"layers": {"zh": "%d 层", "en": "%d"},
	"g_trips": {"zh": "一路几战（探索体力 %d）", "en": "A run of fights (vitality %d)"},
	"trip_made": {"zh": "构造：精英原扣 3", "en": "Constructed: an elite loss of 3"},
	"trip_real": {"zh": "真实：精英 2、普通 1", "en": "Real: elite 2, battle 1"},
	"book": {"zh": "战前预约%s", "en": "Book %s before the fights"},
	"status_keep": {"zh": "%s · %s · 生命 %s / %s · %s 秒结束", "en": "%s · %s · Health %s / %s · ended at %s s"},
	"won": {"zh": "胜", "en": "won"},
	"lost": {"zh": "败", "en": "lost"},
	"timeout": {"zh": "时间到，双方都在", "en": "time up, both standing"},
	"g_plan": {"zh": "战前", "en": "Before the fight"},
	"plan_none": {"zh": "这一场没有牌起作用", "en": "No card acts in this fight"},
	"plan_shield": {"zh": "%s 负重 %d / %d → 开场盾 %d", "en": "%s weight %d / %d → opening shield %d"},
	"plan_p4": {"zh": "%s 算上 %s → 前 6 秒格挡 +%d", "en": "%s counts %s → block +%d for the first 6 s"},
	"plan_p4_none": {"zh": "%s 没有一件够 4 格的普通实物", "en": "%s nothing common of 4 cells or more"},
	"plan_s4": {"zh": "%s %s → 前 4 秒格挡 +%d，本战仍占格计重，战后还在", "en": "%s %s → block +%d for the first 4 s; it still takes its cells and weight, and stays after"},
	"plan_s4_no": {"zh": "%s %s 不行：%s", "en": "%s %s cannot: %s"},
	"plan_p3": {"zh": "%s %d 层 → 生命首次低于 40%% 且活着时回复 %d", "en": "%s %d layers → %d Health back the first time Health falls below 40%% alive"},
	"g_with": {"zh": "与同场无牌比", "en": "Against the same fight with no card"},
	"with_row": {"zh": "生命与护甲共失 %s → %s · 被格挡 %s → %s · 剩余生命 %s → %s", "en": "Health and armour lost %s → %s · blocked %s → %s · Health left %s → %s"},
	"g_hits": {"zh": "挨打", "en": "Hits on you"},
	"hit": {"zh": "%s 秒：原始 %s · 格挡 %s · 开场盾 %s · 护甲 %s → 扣生命 %s", "en": "%s s: raw %s · block %s · opening shield %s · armour %s → Health lost %s"},
	"hits_more": {"zh": "……另有 %d 击", "en": "... %d more hits"},
	"g_guard": {"zh": "格挡层", "en": "Block layer"},
	"guard": {"zh": "%s 秒：格挡 %s → %s", "en": "%s s: block %s → %s"},
	"guard_none": {"zh": "这一场格挡层没有变", "en": "The block layer did not change this fight"},
	"g_endure": {"zh": "硬撑", "en": "Hold on"},
	"endure": {"zh": "%s 秒生命降到 %s / %s：回复 %s", "en": "%s s Health fell to %s / %s: %s back"},
	"endure_dead": {"zh": "%s 秒生命归零：不回复", "en": "%s s Health at 0: nothing back"},
	"endure_none": {"zh": "这一场没有低于四成，或没有层数", "en": "Never below 40% this fight, or no layers"},
	"g_trip": {"zh": "一路几战", "en": "The run of fights"},
	"trip_row": {"zh": "第 %d 战 %s：%s · 应扣 %d · 减 %d%s · 实扣 %d · 体力剩 %d · 层 %d → %d%s", "en": "Fight %d %s: %s · cost %d · cut %d%s · lost %d · vitality left %d · layers %d → %d%s"},
	"trip_by": {"zh": "（%s）", "en": " (%s)"},
	"trip_heal": {"zh": " · 回复 %s", "en": " · %s back"},
	"trip_no_book": {"zh": "%s 没预约上：%s", "en": "%s not booked: %s"},
	"trip_over": {"zh": "体力耗尽，这一局到此为止", "en": "No vitality left: the run ends here"},
	"tech": {"zh": "不屈", "en": "Unyielding"},
	"g_eight": {"zh": "八张牌：无牌 / 持牌但用不上 · 无牌 / 用上", "en": "Eight cards: no card / held but unused · no card / used"},
	"eight_row": {"zh": "%s（%s）：%d / %d · %d / %d", "en": "%s (%s): %d / %d · %d / %d"},
	"eight_diff": {"zh": "应测 8 张，实测 %d 张，差集：%s", "en": "8 to test, %d tested, the difference: %s"},
	"none": {"zh": "无", "en": "none"},
	"metric_through": {"zh": "生命与护甲共失", "en": "Health and armour lost"},
	"metric_hp": {"zh": "剩余生命", "en": "Health left"},
	"metric_time": {"zh": "用时", "en": "time"},
	"metric_lost": {"zh": "实扣体力", "en": "vitality lost"},
}

const CARD_TEXT := {
	"03P1": [{"zh": "以身护货", "en": "Guard the Goods"}, {"zh": "开战时按实际负重除以负重上限：到 50% / 80% / 100% 给 8 / 16 / 24 开场盾，取最高档，超重不再加。", "en": "At a fight's start, the real weight over the capacity: at 50% / 80% / 100%, 8 / 16 / 24 opening shield, the highest tier only; overweight adds no more."}],
	"03P2": [{"zh": "轻装赶路", "en": "Travel Light"}, {"zh": "低于半载时，每步行首次到达 3 个不同普通点，下一次低于半载的普通移动少 1 时间；最多存 1 次，每章最多兑现 3 次。", "en": "Below half load, each 3 different normal nodes first reached on foot make the next normal move below half load take 1 less time; 1 stored at most, 3 cashed a chapter at most."}],
	"03P3": [{"zh": "硬撑", "en": "Hold On"}, {"zh": "每因战败实际失去 1 点探索体力且幸存，此后每战生命首次降到 40% 以下且活着时回复 5 生命，最多 5 层。", "en": "For each vitality really lost to a defeat that you live through, each later fight gives 5 Health back the first time Health falls below 40% alive; 5 layers at most."}],
	"03P4": [{"zh": "压仓", "en": "Ballast"}, {"zh": "开战时每带一件占至少 4 格的普通实物，前 6 秒格挡 +1，最多 +3。", "en": "At a fight's start, each common real item of 4 cells or more carried gives block +1 for the first 6 s, +3 at most."}],
	"03S1": [{"zh": "扛过去", "en": "Shoulder It"}, {"zh": "超重的普通移动前：多付 1 金，抵掉至多 1 点超重附加时间，硬上限照旧。", "en": "Before an overweight normal move: pay 1 gold more to take off up to 1 overweight extra time; the hard cap stays."}],
	"03S2": [{"zh": "疾走", "en": "Hurry"}, {"zh": "低于半载的普通移动前：多付 3 金，基础耗时减 1，最低 1；不能与【轻装赶路】同一步兑现。", "en": "Before a normal move below half load: pay 3 gold more, base time -1, 1 at least; not on the same move Travel Light is cashed."}],
	"03S3": [{"zh": "喘息", "en": "Breather"}, {"zh": "普通或精英战前：预约失利保护，损失的探索体力减 1，原本扣正数的至少仍扣 1，与不屈取高。", "en": "Before a normal or elite fight: book a loss guard, the vitality lost is 1 less; a positive loss still takes 1 at least; the higher of it and Unyielding."}],
	"03S4": [{"zh": "卸货", "en": "Unload"}, {"zh": "战前选 1 件至少两格的普通非战斗货：本战仍占格计重，前 4 秒格挡 +2，战后物品保留。", "en": "Before a fight, pick one common non-fight good of 2 cells or more: it still takes its cells and weight, block +2 for the first 4 s, and it stays after."}],
}

const SCENE_TEXT := {
	"a2_none": {"zh": "无牌", "en": "No card"},
	"a2_ballast": {"zh": "压仓三件", "en": "Ballast, three"},
	"a2_ballast_two": {"zh": "压仓两件", "en": "Ballast, two"},
	"a2_unload": {"zh": "卸货", "en": "Unload"},
	"a2_unload_fight": {"zh": "卸参战件", "en": "Unload a fight piece"},
	"a2_both": {"zh": "压仓加卸货", "en": "Both"},
	"a2_edges": {"zh": "4 / 6 秒边界", "en": "4 / 6 s edges"},
	"a2_shield": {"zh": "开场盾", "en": "Opening shield"},
	"a2_endure_40": {"zh": "刚好四成", "en": "Exactly 40%"},
	"a2_endure_below": {"zh": "低于四成", "en": "Below 40%"},
	"a2_endure_lethal": {"zh": "致死", "en": "Lethal"},
	"a2_endure_cross": {"zh": "反复跨线", "en": "Crossing again"},
	"a2_lose": {"zh": "战败", "en": "Lost"},
}

const WHY_TEXT := {
	"over_hard": {"zh": "超过硬上限，一步也走不了", "en": "over the hard cap, no move at all"},
	"no_road": {"zh": "不相邻", "en": "not a neighbour"},
	"not_held": {"zh": "没持这张牌", "en": "that card is not held"},
	"not_normal": {"zh": "传送不能用牌", "en": "a portal takes no card"},
	"not_over": {"zh": "这一步没有超重附加时间", "en": "this move has no overweight extra time"},
	"not_light": {"zh": "没低于半载", "en": "not below half load"},
	"no_gain": {"zh": "基础耗时已是 1", "en": "the base time is 1 already"},
	"no_gold": {"zh": "金不够", "en": "not enough gold"},
	"not_carried": {"zh": "没带着", "en": "not carried"},
	"fight": {"zh": "武器、护甲和盾不算货", "en": "weapons, armour and shields are not goods"},
	"small": {"zh": "不到两格", "en": "under 2 cells"},
	"not_fight": {"zh": "只在普通或精英战前", "en": "only before a normal or elite fight"},
	"s2": {"zh": "这一步用了【疾走】", "en": "Hurry is used on this move"},
	"chapter": {"zh": "本章已兑现 3 次", "en": "3 cashed this chapter"},
	"zero": {"zh": "这一步本就不花时间", "en": "this move costs no time already"},
}

## The practice's state, the window's own
var half := ROAD
## Travel: {cap, cards, acts [[verb, arg, opts]], s1, s2, preset}
var road: Dictionary = {}
var practice: P07BrutusLoadPractice = null
## A save made in the window: {text, acts, at {here, clock, gold, stored, count, log}}
var saved: Dictionary = {}
## Keep: {scene, held, s4, layers, trip, book}
var keep: Dictionary = {}
var fight_out: Dictionary = {}
var fight_bare: Dictionary = {}
var trip_rows: Array = []
var message := ""

static var _eight: Dictionary = {}
static var _routes: Array = []

var half_keys: Dictionary = {}
var cap_keys: Dictionary = {}
var card_keys: Dictionary = {}
var good_keys: Dictionary = {}
var floor_keys: Dictionary = {}
var move_keys: Dictionary = {}
var act_keys: Dictionary = {}
var route_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var s4_keys: Dictionary = {}
var layer_keys: Dictionary = {}
var trip_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var map_view: P07BrutusLoadMap = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _keep_left := 0
var _opened_with := ROAD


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


static func scene_name(s: String) -> String:
	return UiText.pick(SCENE_TEXT[s], s) if SCENE_TEXT.has(s) else s


static func good_name(key: String) -> String:
	return String(M.good(key)["name"]) if M.GOODS.has(key) else key


static func node_name(p: P07BrutusLoadPractice, id: int) -> String:
	return NodeText.label_of(p.graph().get_node(id).type) if p.graph().has_node(id) else str(id)


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func t_of(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


## at: "road", "keep", a scene of [constant P07BrutusLoadFight.SCENES], or "route:<route>:<variant>"
static func open(host: Node, at: String = ROAD) -> P07BrutusLoadWindow:
	if host == null:
		return null
	var w := P07BrutusLoadWindow.new()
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
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


func _begin(at: String) -> void:
	road = {"cap": M.CAP_BRUTUS, "cards": _road_cards(), "acts": [], "s1": false, "s2": false, "preset": ""}
	keep = {"scene": "a2_ballast", "held": [], "s4": "", "layers": 0, "trip": F.TRIP_MADE, "book": true}
	saved = {}
	message = ""
	_replay_road(false)
	if at.begins_with("route:"):
		var parts := at.split(":")
		if parts.size() == 3:
			pick_route(parts[1], parts[2])
			return
	if F.SCENES.has(at):
		half = KEEP
		pick_scene(at)
		return
	half = KEEP if at == KEEP else ROAD
	if half == KEEP:
		pick_scene("a2_ballast")
		return
	_refresh()


static func _road_cards() -> Array:
	var out: Array = []
	for c in K.TRIPS[K.TRIP_ROAD]:
		if String(c) != K.GENERIC:
			out.append(String(c))
	return out


#region actions
func pick_half(m: String) -> void:
	if _closed or not HALVES.has(m) or m == half:
		return
	half = m
	message = ""
	if half == KEEP and fight_out.is_empty():
		pick_scene(String(keep["scene"]))
		return
	_refresh()


## Hold or drop a card (five at most): the travel half's cards or the keep half's
func toggle_card(c: String) -> void:
	if _closed or not K.ALL.has(c):
		return
	var held: Array = road["cards"] if half == ROAD else keep["held"]
	message = ""
	if held.has(c):
		held.erase(c)
	elif held.size() >= MAX_HELD:
		message = tx("m_full")
	else:
		held.append(c)
	if half == ROAD:
		road["preset"] = ""
		_replay_road()
	else:
		_replay_keep()


func set_cap(key: String) -> void:
	if _closed or not M.CAPS.has(key):
		return
	road["cap"] = key
	road["preset"] = ""
	message = ""
	_replay_road()


func drop_good(key: String) -> void:
	if _closed:
		return
	message = ""
	var why := practice.drop(key)
	if why == P.X_OK:
		_did(["drop", key])
	else:
		message = why_text(why)
	_refresh()


func pick_good(key: String) -> void:
	if _closed:
		return
	message = ""
	var why := practice.pick(key)
	if why == P.X_OK:
		_did(["pick", key])
	else:
		message = why_text(why)
	_refresh()


## 03S1 / 03S2 asked for the next move (only while held)
func toggle_ask(card: String) -> void:
	if _closed or not ["s1", "s2"].has(card):
		return
	road[card] = not bool(road[card])
	message = ""
	_refresh()


func move_to(id: int) -> void:
	if _closed:
		return
	var opts := {"s1": bool(road["s1"]), "s2": bool(road["s2"])}
	var b := practice.step_to(id, opts)
	if bool(b.get("made", false)):
		_did(["step", id, opts])
		road["s1"] = false
		road["s2"] = false
		message = tx("m_moved") % [id, int(b["time"]), int(b["fee"])]
	else:
		message = tx("bill_no") % [id, node_name(practice, id), why_text(String(b["why"]))]
	_refresh()


func wait_one() -> void:
	if _closed:
		return
	practice.wait(1)
	_did(["wait", 1])
	message = ""
	_refresh()


func next_chapter() -> void:
	if _closed:
		return
	practice.next_chapter()
	_did(["chapter"])
	message = ""
	_refresh()


func undo() -> void:
	if _closed:
		return
	var acts: Array = road["acts"]
	if acts.is_empty():
		message = tx("m_nothing")
		_refresh()
		return
	acts.pop_back()
	road["preset"] = ""
	message = ""
	_replay_road()


func save_now() -> void:
	if _closed:
		return
	saved = {"text": JSON.stringify(practice.to_dict()), "acts": (road["acts"] as Array).duplicate(true),
		"at": _mark(practice), "cards": (road["cards"] as Array).duplicate(), "cap": String(road["cap"])}
	message = tx("m_saved") % [practice.chapter(), practice.here(), practice.clock()]
	_refresh()


func load_saved() -> void:
	if _closed:
		return
	if saved.is_empty():
		message = tx("m_no_save")
		_refresh()
		return
	var back := P.restore(JSON.parse_string(String(saved["text"])))
	if back == null or _mark(back) != saved["at"]:
		message = tx("m_load_bad")
		_refresh()
		return
	practice = back
	road["acts"] = (saved["acts"] as Array).duplicate(true)
	road["cards"] = (saved["cards"] as Array).duplicate()
	road["cap"] = String(saved["cap"])
	road["preset"] = ""
	message = tx("m_loaded")
	_refresh()


## What a read-back must keep
static func _mark(p: P07BrutusLoadPractice) -> Array:
	return [p.chapter(), p.here(), p.clock(), p.gold(), int(p.p2()["stored"]), int(p.p2()["count"]), p.cashed(),
		(p.record["log"] as Array).size(), p.carried().duplicate(), p.weight()]


## A sample route: the route's cards (none for no card) and its moves; the cards ask where they help when used
func pick_route(route: String, variant: String) -> void:
	if _closed or not P.ROUTES.has(route) or not P.VARIANTS.has(variant):
		return
	half = ROAD
	road["cards"] = [] if variant == P.NONE else _road_cards()
	road["cap"] = M.CAP_BRUTUS
	var acts: Array = []
	for a in P.ROUTES[route]:
		if String(a[0]) == "step":
			acts.append(["step", int(a[1]), {"auto": variant == P.USE}])
		else:
			acts.append((a as Array).duplicate())
	road["acts"] = acts
	road["preset"] = route + ":" + variant
	road["s1"] = false
	road["s2"] = false
	message = ""
	_replay_road()


func _did(a: Array) -> void:
	(road["acts"] as Array).append(a)
	road["preset"] = ""


## The travel half from the start: the cards and capacity, then every act kept (one that no longer goes is dropped)
func _replay_road(draw_now: bool = true) -> void:
	practice = P.open(road["cards"], {"cap": String(road["cap"])})
	var kept: Array = []
	for a in road["acts"]:
		var ok := false
		match String(a[0]):
			"step":
				ok = bool(practice.step_to(int(a[1]), a[2] if a.size() > 2 else {}).get("made", false))
			"chapter":
				practice.next_chapter()
				ok = true
			_:
				ok = String(practice.act(a, false)["why"]) == P.X_OK
		if ok:
			kept.append(a)
	road["acts"] = kept
	if draw_now:
		_refresh()


func pick_scene(s: String) -> void:
	if _closed or not F.SCENES.has(s):
		return
	half = KEEP
	var row: Dictionary = F.SCENES[s]
	keep["scene"] = s
	keep["held"] = (row.get("held", []) as Array).duplicate()
	keep["s4"] = String(row.get("s4", ""))
	keep["layers"] = int(row.get("layers", 0))
	message = ""
	_replay_keep()


func set_s4(key: String) -> void:
	if _closed:
		return
	keep["s4"] = key
	_replay_keep()


func set_layers(v: int) -> void:
	if _closed:
		return
	keep["layers"] = clampi(v, 0, int(R.NUMBERS["p3_max"]))
	_replay_keep()


func pick_trip(key: String) -> void:
	if _closed or not F.TRIP_SAMPLES.has(key):
		return
	keep["trip"] = key
	_replay_keep()


func toggle_book() -> void:
	if _closed:
		return
	keep["book"] = not bool(keep["book"])
	_replay_keep()


func _replay_keep() -> void:
	var scene := String(keep["scene"])
	fight_out = F.play(scene, {"held": keep["held"], "s4": keep["s4"], "layers": keep["layers"]})
	fight_bare = F.play(scene, {"held": [], "s4": "", "layers": 0})
	trip_rows = F.trip_sample(String(keep["trip"]), keep["held"], bool(keep["book"]))
	if _eight.is_empty():
		_eight = F.eight_ids()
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


#region travel texts
func level_name() -> String:
	return R.rules().name_of(R.level_of(practice.weight(), practice.cap()))


func status_lines() -> Array[String]:
	var p := practice
	var res: Array[String] = [tx("status_road") % [p.chapter(), p.here(), node_name(p, p.here()), p.clock(), p.gold(),
		p.weight(), p.cap(), level_name(), p.hard()]]
	if p.holds("03P1"):
		res.append(tx("shield_now") % [card_name("03P1"), p.shield_now()])
	if p.holds("03P2"):
		res.append(tx("p2_line") % [card_name("03P2"), int(p.p2()["count"]), int(p.p2()["stored"]), p.cashed()])
	return res


func bill_line(id: int) -> String:
	var b := practice.look(id, {"s1": bool(road["s1"]), "s2": bool(road["s2"])})
	var nm := node_name(practice, id)
	if String(b["why"]) != R.W_OK:
		return tx("bill_no") % [id, nm, why_text(String(b["why"]))]
	var parts: PackedStringArray = [tx("bill") % [id, nm, int(b["time"]), int(b["old"]), int(b["fee"])]]
	if String(b["kind"]) != "step":
		parts.append(tx("b_portal"))
	if int(b["extra"]) > 0:
		parts.append(tx("b_extra") % int(b["extra"]))
	if int(b["s1"]["cut"]) > 0:
		parts.append(tx("b_s1") % [card_name("03S1"), int(b["s1"]["cut"])])
	if int(b["s2"]["cut"]) > 0:
		parts.append(tx("b_s2") % [card_name("03S2"), int(b["s2"]["cut"])])
	var pw := String(b["p2"]["why"])
	if pw == R.P_OK:
		parts.append(tx("b_p2") % [card_name("03P2"), int(b["p2"]["cut"])])
	elif pw != R.P_NONE:
		parts.append(tx("b_p2_no") % why_text(pw))
	return " · ".join(parts)


func neighbours() -> Array[int]:
	var out: Array[int] = []
	for id in practice.graph().node_ids():
		if id != practice.here() and practice.intent_to(id) != null:
			out.append(id)
	out.sort()
	return out


static func routes() -> Array:
	if _routes.is_empty():
		for r in P.ROUTE_KEYS:
			for v in P.VARIANTS:
				_routes.append({"route": r, "variant": v, "result": P.run_route(r, v).result()})
	return _routes


static func route_name(route: String, variant: String) -> String:
	return tx("route") % [tx("route_" + route), tx("var_" + variant)]


func compare_lines() -> Array[String]:
	var res: Array[String] = []
	for row in routes():
		var r: Dictionary = row["result"]
		var shields: PackedStringArray = []
		for f in r["fights"]:
			shields.append(str(int(f[2])))
		res.append(tx("cmp_row") % [route_name(String(row["route"]), String(row["variant"])), int(r["time"]), int(r["old"]),
			int(r["fee"]), int(r["peak"]), int(r["hard"]), " / ".join(shields) if not shields.is_empty() else tx("none"),
			int(r["got"]), int(r["used"])])
	return res


func log_lines() -> Array[String]:
	var res: Array[String] = []
	for row in practice.record["log"]:
		var d := row as Dictionary
		match String(d["act"]):
			"open":
				res.append(tx("l_open") % [int(d["weight"]), int(d["cap"])])
			"take":
				res.append(tx("l_take") % [int(d["slot"]), card_name(String(d["card"]))])
			"drop", "pick":
				res.append(tx("l_" + String(d["act"])) % [int(d["at"]), good_name(String(d["key"])), int(d["weight"])])
			"step":
				var more := ""
				if String(d["count"]) == R.C_OK:
					more += tx("l_count")
				if String(d["p2"]) == R.P_OK:
					more += tx("l_cash")
				res.append(tx("l_step") % [int(d["from"]), int(d["to"]), int(d["time"]), int(d["old"]), int(d["fee"]), more])
			"refused":
				res.append(tx("l_refused") % [int(d["to"]), why_text(String(d["why"]))])
			"wait":
				res.append(tx("l_wait") % [int(d["at"]), int(d["time"])])
			"chapter":
				res.append(tx("l_chapter") % [int(d["chapter"]), (d["left"] as Array).size(), int(d["stored"]), int(d["count"])])
			"fight":
				res.append(tx("l_fight") % [int(d["node"]), int(d["weight"]), int(d["shield"])])
	if res.size() > LOG_SHOWN:
		res = res.slice(res.size() - LOG_SHOWN)
	return res
#endregion


#region keep texts
func status_keep() -> String:
	var w := int(fight_out["winner"])
	var how := tx("won") if w == 0 else (tx("lost") if w == 1 else tx("timeout"))
	return tx("status_keep") % [scene_name(String(keep["scene"])), how, n(int(fight_out["my_hp"])), n(int(fight_out["my_max"])),
		t_of(int(fight_out["end"]))]


func kit_lines() -> Array[String]:
	var res: Array[String] = []
	for k in F.kit_of(String(F.row_of(String(keep["scene"])).get("kit", "heavy"))):
		var g := M.good(k)
		res.append(tx("kit_row") % [String(g["name"]), int(g["weight"]), int(g["cells"]), tx("kit_fight") if bool(g["fight"]) else ""])
	return res


func carried_keep() -> Array[String]:
	return F.kit_of(String(F.row_of(String(keep["scene"])).get("kit", "heavy")))


func plan_lines() -> Array[String]:
	var plan: Dictionary = fight_out["plan"]
	var held: Array = keep["held"]
	var res: Array[String] = []
	if held.has("03P1"):
		res.append(tx("plan_shield") % [card_name("03P1"), int(plan["weight"]), int(plan["cap"]), int(plan["shield"])])
	if held.has("03P4"):
		if (plan["counted"] as Array).is_empty():
			res.append(tx("plan_p4_none") % card_name("03P4"))
		else:
			var names: PackedStringArray = []
			for k in plan["counted"]:
				names.append(good_name(String(k)))
			res.append(tx("plan_p4") % [card_name("03P4"), "、".join(names), int(plan["p4_block"])])
	if String(plan["s4"]) != "":
		if String(plan["s4_why"]) == R.W_OK:
			res.append(tx("plan_s4") % [card_name("03S4"), good_name(String(plan["s4"])), int(plan["s4_block"])])
		else:
			res.append(tx("plan_s4_no") % [card_name("03S4"), good_name(String(plan["s4"])), why_text(String(plan["s4_why"]))])
	if held.has("03P3"):
		res.append(tx("plan_p3") % [card_name("03P3"), int(plan["layers"]), R.heal_of(int(plan["layers"]))])
	if res.is_empty():
		res.append(tx("plan_none"))
	return res


func with_line() -> String:
	return tx("with_row") % [n(F.through(fight_bare)), n(F.through(fight_out)), n(F.blocked_total(fight_bare)),
		n(F.blocked_total(fight_out)), n(int(fight_bare["my_hp"])), n(int(fight_out["my_hp"]))]


func hit_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = fight_out["taken"]
	for i in mini(all.size(), HITS_SHOWN):
		var h: Dictionary = all[i]
		res.append(tx("hit") % [t_of(int(h["t"])), n(int(h["raw"])), n(int(h["block"])), n(int(h["shield"])), n(int(h["armor"])),
			n(int(h["amount"]))])
	if all.size() > HITS_SHOWN:
		res.append(tx("hits_more") % (all.size() - HITS_SHOWN))
	return res


func guard_lines() -> Array[String]:
	var res: Array[String] = []
	for l in fight_out["lines"]:
		var d := l as Dictionary
		if String(d["act"]) == E.A_GUARD:
			res.append(tx("guard") % [t_of(int(d["t"])), n(int(d["from"])), n(int(d["to"]))])
	if res.is_empty():
		res.append(tx("guard_none"))
	return res


func endure_line() -> String:
	var d: Dictionary = fight_out["endure"]
	if d.is_empty():
		return tx("endure_none")
	if String(d["act"]) == E.A_ENDURE_DEAD:
		return tx("endure_dead") % t_of(int(d["t"]))
	return tx("endure") % [t_of(int(d["t"])), n(int(d["hp"])), n(int(d["max"])), n(int(d["got"]))]


func trip_lines() -> Array[String]:
	var res: Array[String] = []
	for r in trip_rows:
		var row := r as Dictionary
		var w := int(row["winner"])
		var how := tx("won") if w == 0 else (tx("lost") if w == 1 else tx("timeout"))
		var by := ""
		match String(row["by"]):
			"s3":
				by = tx("trip_by") % card_name("03S3")
			"tech":
				by = tx("trip_by") % tx("tech")
		var heal := ""
		var e: Dictionary = row["endure"]
		if not e.is_empty() and String(e["act"]) == E.A_ENDURE:
			heal = tx("trip_heal") % n(int(e["got"]))
		res.append(tx("trip_row") % [int(row["n"]), NodeText.label_of(StringName(String(row["kind"]))), how, int(row["cost"]),
			int(row["cut"]), by, int(row["lost"]), int(row["vit"]), int(row["layers_in"]), int(row["layers_out"]), heal])
		if String(row["why"]) != R.W_OK and String(row["why"]) != "":
			res.append(tx("trip_no_book") % [card_name("03S3"), why_text(String(row["why"]))])
		if int(row["vit"]) <= 0:
			res.append(tx("trip_over"))
	return res


func eight_lines() -> Array[String]:
	var res: Array[String] = []
	if _eight.is_empty():
		return res
	for r in _eight["rows"]:
		var d := r as Dictionary
		res.append(tx("eight_row") % [card_name(String(d["card"])), tx("metric_" + String(d["metric"])), int(d["none_unused"]),
			int(d["held_unused"]), int(d["none_used"]), int(d["used"])])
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


## The chips shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in [["m", half_keys], ["c", cap_keys], ["h", card_keys], ["g", good_keys], ["f", floor_keys], ["v", move_keys],
			["k", act_keys], ["r", route_keys], ["s", scene_keys], ["u", s4_keys], ["l", layer_keys], ["t", trip_keys]]:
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


func _cards_group(held: Array) -> void:
	_line_in(_list, tx("g_held"), 17, GOLD)
	var cf := _flow(_list, "Cards")
	for c in K.ALL:
		var cid := c
		card_keys[c] = _chip(cf, card_name(c), held.has(c), func(): toggle_card(cid))
	_line_in(_list, slots_line(held), 13, DIM)


func _rules_of(held: Array) -> void:
	for c in K.ALL:
		if held.has(c):
			_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)


func _refresh_list() -> void:
	_clear(_list)
	for d in [half_keys, cap_keys, card_keys, good_keys, floor_keys, move_keys, act_keys, route_keys, scene_keys, s4_keys,
			layer_keys, trip_keys]:
		d.clear()
	map_view = null
	var mf := _flow(_list, "Modes")
	for m in HALVES:
		var mm := m
		half_keys[m] = _chip(mf, tx("mode_" + m), m == half, func(): pick_half(mm))
	if half == ROAD:
		_road_list()
	else:
		_keep_list()


func _road_list() -> void:
	map_view = P07BrutusLoadMap.new()
	_list.add_child(map_view)
	map_view.show_practice(practice)
	_line_in(_list, tx("legend"), 13, DIM)
	_line_in(_list, tx("g_cap"), 17, GOLD)
	var capf := _flow(_list, "Caps")
	for c in M.CAPS:
		var ck := c
		cap_keys[c] = _chip(capf, tx("cap_" + c) % M.cap_of(c), c == String(road["cap"]), func(): set_cap(ck))
	_cards_group(road["cards"])
	_line_in(_list, tx("g_carry"), 17, GOLD)
	var gf := _flow(_list, "Carried")
	for k in practice.carried():
		var key := String(k)
		good_keys[key] = _chip(gf, tx("good") % [good_name(key), int(M.good(key)["weight"])], false, func(): drop_good(key))
	_line_in(_list, tx("g_ground"), 17, GOLD)
	var here_goods := practice.ground_of(practice.here())
	if here_goods.is_empty():
		_line_in(_list, tx("ground_none"), 13, DIM)
	else:
		var ff := _flow(_list, "Ground")
		for k in here_goods:
			var key := String(k)
			floor_keys[key] = _chip(ff, tx("good") % [good_name(key), int(M.good(key)["weight"])], false, func(): pick_good(key))
	_line_in(_list, tx("g_move"), 17, GOLD)
	var vf := _flow(_list, "Moves")
	for id in neighbours():
		var to := id
		move_keys[id] = _chip(vf, tx("move") % [id, node_name(practice, id)], false, func(): move_to(to))
	var kf := _flow(_list, "Keys")
	for pair in [["s1", "03S1"], ["s2", "03S2"]]:
		if practice.holds(String(pair[1])):
			var ask := String(pair[0])
			act_keys[ask] = _chip(kf, tx("ask") % card_name(String(pair[1])), bool(road[ask]), func(): toggle_ask(ask))
	act_keys["wait"] = _chip(kf, tx("k_wait"), false, wait_one)
	act_keys["chapter"] = _chip(kf, tx("k_chapter"), false, next_chapter)
	act_keys["undo"] = _chip(kf, tx("k_undo"), false, undo)
	act_keys["save"] = _chip(kf, tx("k_save"), false, save_now)
	act_keys["load"] = _chip(kf, tx("k_load"), false, load_saved)
	_line_in(_list, tx("g_routes"), 17, GOLD)
	var rf := _flow(_list, "Routes")
	for r in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var rk := r
			var rv := v
			route_keys[r + ":" + v] = _chip(rf, route_name(r, v), String(road["preset"]) == r + ":" + v, func(): pick_route(rk, rv))
	_rules_of(road["cards"])


func _keep_list() -> void:
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var sf := _flow(_list, "Scenes")
	for s in F.SCENE_ORDER:
		var sc := s
		scene_keys[s] = _chip(sf, scene_name(s), s == String(keep["scene"]), func(): pick_scene(sc))
	_cards_group(keep["held"])
	var carried := carried_keep()
	_line_in(_list, tx("g_kit") % [M.weight_of(carried), M.brutus_cap()], 17, GOLD)
	for s in kit_lines():
		_line_in(_list, s, 13, INK)
	var held: Array = keep["held"]
	if held.has("03S4"):
		_line_in(_list, tx("g_s4") % card_name("03S4"), 15, GOLD)
		var uf := _flow(_list, "PickS4")
		s4_keys["-"] = _chip(uf, tx("k_unset"), String(keep["s4"]) == "", func(): set_s4(""))
		for k in carried:
			var key := String(k)
			s4_keys[key] = _chip(uf, good_name(key), String(keep["s4"]) == key, func(): set_s4(key))
	if held.has("03P3"):
		_line_in(_list, tx("g_layers") % card_name("03P3"), 15, GOLD)
		var lf := _flow(_list, "Layers")
		for i in int(R.NUMBERS["p3_max"]) + 1:
			var lv := i
			layer_keys[i] = _chip(lf, tx("layers") % i, int(keep["layers"]) == i, func(): set_layers(lv))
	_line_in(_list, tx("g_trips") % F.VITALITY, 17, GOLD)
	var tf := _flow(_list, "Trips")
	for t in F.TRIP_ORDER:
		var tk := t
		trip_keys[t] = _chip(tf, tx("trip_" + t), String(keep["trip"]) == t, func(): pick_trip(tk))
	trip_keys["book"] = _chip(tf, tx("book") % card_name("03S3"), bool(keep["book"]), toggle_book)
	_rules_of(held)


func _section(head: String, rows: Array, ink: Color = INK) -> void:
	_line_in(_right, head, 17, GOLD)
	for s in rows:
		_line_in(_right, String(s), 14, ink)


func _refresh_right() -> void:
	_clear(_right)
	if half == ROAD:
		for s in status_lines():
			_line_in(_right, s, 16, INK)
		if message != "":
			_line_in(_right, message, 16, GOLD)
		var bills: Array[String] = []
		for id in neighbours():
			bills.append(bill_line(id))
		_section(tx("g_next"), bills)
		_section(tx("g_cmp"), compare_lines())
		_section(tx("g_log"), log_lines(), DIM)
		return
	_line_in(_right, status_keep(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	_section(tx("g_plan"), plan_lines())
	_section(tx("g_with"), [with_line()])
	_section(tx("g_hits"), hit_lines())
	_section(tx("g_guard"), guard_lines())
	_section(tx("g_endure"), [endure_line()])
	_section(tx("g_trip"), trip_lines())
	_section(tx("g_eight"), eight_lines(), DIM)


func _refresh() -> void:
	if _list == null or practice == null:
		return
	if half == KEEP and fight_out.is_empty():
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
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
	(_list.get_parent() as ScrollContainer).scroll_vertical = _keep_left
#endregion
