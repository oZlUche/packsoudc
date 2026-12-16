## P07-L2-03 Andreus's opener practice window. Marked "practice only". Left: the group (A1 detour or rush, A2 room or
## full, the marks on a small map), the sample, what you and the foe have, this fight's choice (fight, ambush, rush;
## fight, feint) and the four cards in one line each. Right, after [Fight]: the plain fight next to your choice (foe's
## Health at the start, the club's first fire and first hit, the first blow you took, the first-strike bonus, what was
## dealt in the first 6 s), then by time: fires, costs, hits, Health lost, holds, releases, bonuses, failures and why.
## The map group draws the walk: marked directions, the expected cut, every arrival and what it marked or why not, and
## the fight at the end. Keys: [Fight] / [Walk], [Start over], [Back]. Nothing is saved. Opened by
## tools/p07/p07_andreus_opener.gd and tests only; a later pantheon entry can open it the same way ([method open]).
class_name P07AndreusOpenerWindow
extends Window

const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 500, 586)
const REPORT_RECT := Rect2(546, 60, 612, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const RED := Color("e0866a")
const GROUP_MAP := "map"
const GROUPS: Array[String] = ["a1", "a2", GROUP_MAP]
## The timeline shows the first this many seconds
const SHOW_SEC := 7.0
## "Dealt" counts the first this many seconds
const DEALT_SEC := 6.0
const MAP_SIZE := Vector2(580, 236)

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 先手与假退（演练）", "en": "Andreus · opener and feint (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征；对手、地图与借样数值只供演练", "en": "Practice only, no effect on a real run; foes, map and borrowed numbers are for practice"},
	"g_group": {"zh": "演练", "en": "Practice"},
	"grp_a1": {"zh": "绕路还是抢攻", "en": "Detour or rush"},
	"grp_a2": {"zh": "留空还是装满", "en": "Room or full"},
	"grp_map": {"zh": "暗记路线", "en": "Marks on the map"},
	"g_scene": {"zh": "样本", "en": "Sample"},
	"s_a1_plain": {"zh": "不偷袭", "en": "No ambush"},
	"s_a1_direct": {"zh": "直走偷袭", "en": "Straight in"},
	"s_a1_side": {"zh": "绕两侧（两记）", "en": "Both sides (two marks)"},
	"s_a1_rush": {"zh": "绕两侧再抢先", "en": "Both sides, then rush"},
	"s_a1_rush_prep": {"zh": "抢先 + 先手准备", "en": "Rush + first strike"},
	"s_a2_hide": {"zh": "留出空位：藏身全挡", "en": "Room left: hide blocks it all"},
	"s_a2_full": {"zh": "装满：挨下 15", "en": "Full: take the 15"},
	"s_a2_edge_29": {"zh": "2.9 秒才来", "en": "Comes at 2.9 s"},
	"s_a2_edge_30": {"zh": "恰好 3 秒", "en": "Exactly at 3 s"},
	"s_a2_timeout": {"zh": "3 秒没等到", "en": "Nothing by 3 s"},
	"s_a2_dot": {"zh": "流血", "en": "Bleeding"},
	"s_a2_multi": {"zh": "两段攻击", "en": "Two-part strike"},
	"s_a2_between": {"zh": "同刻两击之间", "en": "Between two blows at once"},
	"s_a2_between_ref": {"zh": "对照：只有一击", "en": "Compare: one blow"},
	"s_a2_extra": {"zh": "先来一次追加", "en": "An extra fire first"},
	"s_a2_short": {"zh": "耐力不够", "en": "Short of stamina"},
	"s_a2_heal": {"zh": "挨打后治疗", "en": "Healed after the blow"},
	"s_r_direct": {"zh": "直走", "en": "Straight in"},
	"s_r_sides": {"zh": "绕两侧", "en": "Both sides"},
	"s_r_sides_rush": {"zh": "绕两侧再抢先", "en": "Both sides, then rush"},
	"s_r_back": {"zh": "绕回同一点", "en": "Back to the same point"},
	"s_r_reveal": {"zh": "未揭示的战点", "en": "Unrevealed battle point"},
	"s_r_junction": {"zh": "经岔路", "en": "Through a junction"},
	"s_r_type": {"zh": "战点换类型", "en": "Point changes type"},
	"s_r_enemy": {"zh": "战点换敌人", "en": "Point changes foe"},
	"s_r_no_ambush": {"zh": "进场不偷袭", "en": "In without an ambush"},
	"s_r_hunter": {"zh": "猎手先追上", "en": "A hunter first"},
	"s_r_core": {"zh": "核心", "en": "The core"},
	"s_r_search": {"zh": "搜索遭遇", "en": "Search encounter"},
	"s_r_chapter": {"zh": "换章", "en": "New chapter"},
	"f_me": {"zh": "你：安德烈乌斯，生命 %s，耐力 %s，每秒回 %s", "en": "You: Andreus, Health %s, stamina %s, %s a second"},
	"f_weapon": {"zh": "%s：伤害 %s，每 %s 秒，耗 %s 耐力", "en": "%s: damage %s, every %s s, %s stamina"},
	"f_second": {"zh": "第二件（借样，%s）：伤害 %s，每 %s 秒，耗 %s 耐力", "en": "Second (borrowed, %s): damage %s, every %s s, %s stamina"},
	"f_foe": {"zh": "对手：生命 %s", "en": "Foe: Health %s"},
	"f_foe_w": {"zh": "对手的%s（借样）：伤害 %s，每 %s 秒", "en": "Foe's %s (borrowed): damage %s, every %s s"},
	"f_foe_real": {"zh": "对手的%s：伤害 %s，每 %s 秒，附流血", "en": "Foe's %s: damage %s, every %s s, bleeds"},
	"f_segs": {"zh": "，一次两段", "en": ", two parts a strike"},
	"f_hide": {"zh": "藏身（替身）：对手第一下会扣血的直接攻击最多抵 %s", "en": "Hide (stand-in): the foe's first blow that would take Health loses up to %s"},
	"f_extra": {"zh": "追加（替身）：%s 秒棍棒额外出手一次，不耗耐力", "en": "Extra (stand-in): the club fires once more at %s s, no stamina"},
	"f_heal": {"zh": "治疗（替身）：%s 秒回 %s 生命", "en": "Heal (stand-in): %s Health at %s s"},
	"f_marks": {"zh": "这个战点已有 %s 个暗记", "en": "Marks on this point: %s"},
	"f_held": {"zh": "手上的牌：%s", "en": "Cards held: %s"},
	"f_none": {"zh": "没有", "en": "none"},
	"c_01P1": {"zh": "先手准备", "en": "First strike"},
	"c_01P4": {"zh": "暗记", "en": "Marks"},
	"c_01S1": {"zh": "抢先一步", "en": "Rush"},
	"c_01S4": {"zh": "假退", "en": "Feint"},
	"g_choice": {"zh": "这一战", "en": "This fight"},
	"k_fight": {"zh": "直接开战", "en": "Just fight"},
	"k_ambush": {"zh": "偷袭", "en": "Ambush"},
	"k_rush": {"zh": "偷袭 + 抢先一步", "en": "Ambush + rush"},
	"k_feint": {"zh": "假退", "en": "Feint"},
	"r_01P1": {"zh": "先手准备：开战到你第一次真掉生命前，前三次自主武器命中依次 +3、+6、+9；全挡不断，持续伤害、自伤也算掉血，治疗不重开；追加、调用、反击不占次数。", "en": "First strike: until you first really lose Health, your first three autonomous weapon hits do +3, +6, +9; a full block keeps it, damage over time or self-harm ends it, healing never restarts it; extra, called and counter fires do not count."},
	"r_01P4": {"zh": "暗记：拿牌后第一次走到不同的非战普通点，给相邻、已知、没去过的普通战点记下这个方向，每点最多两向；偷袭那里时每记多削 5%，合计只取整一次。", "en": "Marks: after the card, the first walk to each different non-fight point marks adjacent, known, unvisited battle points from that side, two sides at most; an ambush there cuts 5% more per mark, rounded once."},
	"r_01S1": {"zh": "抢先一步：偷袭的底数从 30% 降到 20%，换一件定时武器的第一次自主出手提前 1.5 秒（最早开战时）；照付偷袭次数和耐力，暗记照算。", "en": "Rush: the ambush base goes from 30% to 20%; one timed weapon's first autonomous fire comes 1.5 s earlier (at the start at most); the use and stamina are paid, marks still count."},
	"r_01S4": {"zh": "假退：放弃这场偷袭，一件定时武器先不出手；对手第一次直接攻击结算完立即出手，3 秒没等到就在第 3 秒出手。打中 +12，那一下你没掉生命则 +20；耐力不够照原样失败，不补加伤。偷袭用完也能选，和抢先一步二选一。", "en": "Feint: give up this ambush; one timed weapon holds its first fire until the foe's first direct attack has settled, or 3 s. A hit does +12, +20 if that attack took no Health; short of stamina it fails as usual with no bonus. Works with no ambush left; not with the rush."},
	"k_go": {"zh": "打一场对照", "en": "Fight both"},
	"k_walk": {"zh": "走一遍", "en": "Walk it"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好这一战的做法，点“打一场对照”：同一个对手，直接开战和你的选择各打一场。", "en": "Not fought yet: pick this fight's choice and press Fight both: the same foe, once just fought and once your way."},
	"e_walk": {"zh": "还没走：点“走一遍”，按这条路一步步走到战点，再开战。", "en": "Not walked yet: press Walk it to walk this way step by step and fight at the end."},
	"h_plain": {"zh": "直接开战", "en": "Just fight"},
	"h_mine": {"zh": "%s（你的选择）", "en": "%s (your choice)"},
	"row_foe": {"zh": "对手开战生命", "en": "Foe's Health at the start"},
	"row_use": {"zh": "用掉偷袭", "en": "Ambush uses spent"},
	"row_first": {"zh": "棍棒首动", "en": "Club's first fire"},
	"row_hit": {"zh": "棍棒第一下", "en": "Club's first hit"},
	"row_taken": {"zh": "你挨的第一下", "en": "First blow you took"},
	"row_prep": {"zh": "先手准备加了", "en": "First strike added"},
	"row_dealt": {"zh": "前 %s 秒打出", "en": "Dealt in the first %s s"},
	"c_sec": {"zh": "%s 秒", "en": "%s s"},
	"c_times": {"zh": "%s 次", "en": "%s"},
	"c_lost": {"zh": "掉 %s", "en": "lost %s"},
	"c_nolost": {"zh": "没掉（%s 被挡下）", "en": "none (%s stopped)"},
	"c_dash": {"zh": "—", "en": "—"},
	"g_time": {"zh": "你的选择，按时间（前 %s 秒）：", "en": "Your way, by time (first %s s):"},
	"l_start": {"zh": "开战", "en": "Start"},
	"l_rush": {"zh": "%s · 抢先一步：%s首动从 %s 秒提前到 %s 秒", "en": "%s · Rush: %s's first fire moves from %s s to %s s"},
	"l_hold": {"zh": "%s · 假退：%s先不出手，最多等到 %s 秒（原本 %s 秒）", "en": "%s · Feint: %s holds its first fire until %s s at most (was %s s)"},
	"l_closed": {"zh": "%s · %s 没生效：%s", "en": "%s · %s not in effect: %s"},
	"l_fire": {"zh": "%s 秒 · 你的%s出手，耗 %s 耐力", "en": "%s s · your %s fires, %s stamina"},
	"l_extra": {"zh": "%s 秒 · 你的%s追加出手，不耗耐力", "en": "%s s · your %s fires extra, no stamina"},
	"l_foe_fire": {"zh": "%s 秒 · 对手的%s出手", "en": "%s s · the foe's %s fires"},
	"l_hit": {"zh": "　打出 %s，对手掉 %s", "en": "  hits %s, the foe loses %s"},
	"l_hit_off": {"zh": "　被对手整下挡掉", "en": "  stopped whole by the foe"},
	"l_taken": {"zh": "　打你 %s，你掉 %s 生命", "en": "  hits you for %s, you lose %s Health"},
	"l_taken_off": {"zh": "　打你 %s，你没掉生命", "en": "  hits you for %s, you lose no Health"},
	"l_dot": {"zh": "%s 秒 · 流血让你掉 %s 生命", "en": "%s s · bleeding takes %s Health"},
	"l_skip": {"zh": "%s 秒 · 你的%s耐力不够，没出手", "en": "%s s · your %s is short of stamina and does not fire"},
	"l_heal": {"zh": "%s 秒 · 你回了 %s 生命", "en": "%s s · you heal %s"},
	"l_go_safe": {"zh": "%s 秒 · 对手第一次直接攻击结算完，你没掉生命：%s立即出手，命中 +20", "en": "%s s · the foe's first direct attack has settled and took no Health: %s fires now, +20 on a hit"},
	"l_go_hurt": {"zh": "%s 秒 · 对手第一次直接攻击结算完，你掉了生命：%s立即出手，命中 +12", "en": "%s s · the foe's first direct attack has settled and took Health: %s fires now, +12 on a hit"},
	"l_feint_hit": {"zh": "　假退 +%s", "en": "  feint +%s"},
	"l_feint_late": {"zh": "　3 秒没等到，超时出手：假退 +%s", "en": "  nothing by 3 s, fires on time out: feint +%s"},
	"l_prep": {"zh": "　先手准备第 %s 下 +%s", "en": "  first strike, hit %s: +%s"},
	"l_prep_end": {"zh": "%s 秒 · 先手准备中断：%s，余下 %s 次作废", "en": "%s s · first strike ends: %s; unused: %s"},
	"l_prep_done": {"zh": "%s 秒 · 先手准备三次都用上了", "en": "%s s · first strike used all three"},
	"y_hit": {"zh": "直接攻击让你掉了生命", "en": "a direct blow took Health"},
	"y_dot": {"zh": "持续伤害让你掉了生命", "en": "damage over time took Health"},
	"y_other": {"zh": "别的伤害让你掉了生命", "en": "other damage took Health"},
	"y_cost": {"zh": "付了生命代价", "en": "a Health cost was paid"},
	"y_hp_lower": {"zh": "生命比先前少了", "en": "Health was lower than before"},
	"l_fail_short": {"zh": "%s 秒 · 假退出手时%s不够：照原样失败，没有加伤；冷却从这次尝试重算", "en": "%s s · short of %s when the feint fires: it fails as usual with no bonus; the cooldown starts from this try"},
	"l_fail_nohit": {"zh": "%s 秒 · 假退那一下没有命中，加伤作废", "en": "%s s · the feint's fire landed no hit; the bonus is lost"},
	"l_lapse": {"zh": "战斗结束时假退还没出手", "en": "The fight ended before the feint fired"},
	"l_undo": {"zh": "　这一下被整下取消：先手 +%s、假退 +%s 退回，先手次数照旧", "en": "  this hit was stopped whole: first strike +%s and feint +%s taken back; the first-strike count stays"},
	"x_no_item": {"zh": "选的不在", "en": "the pick is not there"},
	"x_not_weapon": {"zh": "不是武器", "en": "not a weapon"},
	"x_called": {"zh": "左侧调用件", "en": "a called item"},
	"x_passive": {"zh": "不会自己出手", "en": "never fires on its own"},
	"x_not_timed": {"zh": "不按冷却出手", "en": "not on a cooldown"},
	"x_locked": {"zh": "已选抢先一步", "en": "the rush is taken"},
	"x_stamina": {"zh": "耐力", "en": "stamina"},
	"v_plan": {"zh": "这一战：%s。", "en": "This fight: %s."},
	"v_ambush": {"zh": "偷袭，用掉 1 次，削去 %s%%（%s 个暗记）", "en": "ambush, 1 use, cuts %s%% (marks: %s)"},
	"v_fight": {"zh": "不偷袭，不用偷袭次数", "en": "no ambush, no use spent"},
	"v_refused": {"zh": "这样选不了：%s", "en": "Can not choose this: %s"},
	"p_no_use": {"zh": "没有偷袭次数", "en": "no ambush use left"},
	"p_not_normal": {"zh": "只能在普通战", "en": "ordinary battles only"},
	"p_not_held": {"zh": "没拿这张牌", "en": "this card is not held"},
	"p_weapon": {"zh": "选的武器不行", "en": "the picked weapon can not"},
	"p_locked": {"zh": "两张特殊牌只能用一张", "en": "only one of the two specials"},
	"p_no_fight": {"zh": "这里没有战斗", "en": "there is no fight here"},
	"p_bad_choice": {"zh": "没有这种做法", "en": "no such choice"},
	"p_no_ambush": {"zh": "这一战不能偷袭", "en": "this fight can not be ambushed"},
	"m_S": {"zh": "出生点", "en": "spawn"},
	"m_L": {"zh": "事件点", "en": "event"},
	"m_R": {"zh": "商店", "en": "shop"},
	"m_B": {"zh": "战点 B", "en": "battle B"},
	"m_J": {"zh": "岔路", "en": "junction"},
	"m_C": {"zh": "核心", "en": "core"},
	"m_E": {"zh": "精英", "en": "elite"},
	"m_U": {"zh": "战点 U", "en": "battle U"},
	"m_V": {"zh": "战点 V", "en": "battle V"},
	"m_K": {"zh": "搜索点", "en": "search"},
	"m_cut": {"zh": "−%s%%", "en": "−%s%%"},
	"m_hidden": {"zh": "？", "en": "?"},
	"g_walk": {"zh": "一步步：", "en": "Step by step:"},
	"w_added": {"zh": "到%s：%s 记下来自%s的方向", "en": "At %s: %s marked from %s"},
	"w_none": {"zh": "到%s：没有可标的战点", "en": "At %s: no battle point to mark"},
	"w_seen": {"zh": "到%s：拿牌后来过，不再标", "en": "At %s: been here since the card, nothing new"},
	"w_structure": {"zh": "到%s：结构点不标", "en": "At %s: structure points do not mark"},
	"w_skip_unknown": {"zh": "　%s：还没揭示，不标", "en": "  %s is not revealed, not marked"},
	"w_skip_visited": {"zh": "　%s：打过了，不标", "en": "  %s was fought, not marked"},
	"w_skip_full": {"zh": "　%s：已有两个方向", "en": "  %s already has two sides"},
	"w_cleared": {"zh": "　%s：记号清除（%s）", "en": "  %s's marks are dropped: %s"},
	"w_chapter": {"zh": "　换章：%s 个战点的记号全部清除", "en": "  new chapter: every mark dropped (points: %s)"},
	"z_type_changed": {"zh": "换了类型", "en": "it changed type"},
	"z_enemy_changed": {"zh": "换了敌人", "en": "its foe changed"},
	"z_visited": {"zh": "已经去过", "en": "it was visited"},
	"z_gone": {"zh": "不在了", "en": "it is gone"},
	"w_fight": {"zh": "偷袭%s：对手 %s → %s（削 %s%%，用上 %s 个记号）", "en": "Ambush at %s: foe %s → %s (cut %s%%, marks used: %s)"},
	"w_rush": {"zh": "；抢先一步，棍棒首动 %s 秒", "en": "; rush, the club first fires at %s s"},
	"w_feint": {"zh": "%s：假退开战，不偷袭，对手 %s，%s 个记号清除", "en": "Feint at %s: no ambush, foe %s, marks dropped: %s"},
	"w_plain": {"zh": "%s：直接开战，对手 %s，%s 个记号清除", "en": "Fight at %s: foe %s, marks dropped: %s"},
	"w_hunter": {"zh": "猎手先追上：猎手那一战不吃也不清记号", "en": "A hunter first: its fight neither uses nor drops the marks"},
	"w_no_marks": {"zh": "%s：这里的战斗不吃暗记", "en": "the fight at %s does not use marks"},
	"w_view": {"zh": "地图上：%s 有 %s 向记号，偷袭预计削 %s%%（抢先 %s%%）", "en": "On the map: %s, sides marked: %s, an ambush cuts %s%% (rush %s%%)"},
	"w_view_none": {"zh": "地图上没有记号", "en": "No marks on the map"},
}

var group := "a1"
var scene := "a1_side"
var want := "ambush"
## Fights: {mine, plain}; map: the walk ([method P07AndreusOpenerPractice.route]); {} = not yet
var result: Dictionary = {}
var group_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var want_keys: Dictionary = {}
var go_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var map_view: Control = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _grid: GridContainer = null
var _closed := false
var _follow := 0
var _anchor: Control = null
var _keep_left := 0


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at sample [param at] (a scene or a route id)
static func open(host: Node, at: String = "a1_side") -> P07AndreusOpenerWindow:
	if host == null:
		return null
	var w := P07AndreusOpenerWindow.new()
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
	_right = _column(bg, "Fights", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	go_key = UiTheme.make_stone_button(tx("k_go"), go)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [go_key, restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	pick_scene(at)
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
static func scenes_of(g: String) -> Array[String]:
	return P.ROUTE_IDS if g == GROUP_MAP else P.scenes_of(g)


static func group_of(at: String) -> String:
	return GROUP_MAP if P.ROUTES.has(at) else P.group_of(at)


## The choices this group offers
static func wants_of(g: String) -> Array[String]:
	if g == "a2":
		return [P07AndreusOpener.C_FIGHT, P07AndreusOpener.C_FEINT]
	if g == "a1":
		return [P07AndreusOpener.C_FIGHT, P07AndreusOpener.C_AMBUSH, P07AndreusOpener.C_RUSH]
	return []


func pick_group(g: String) -> void:
	if _closed or not (g in GROUPS):
		return
	pick_scene(scenes_of(g)[0])
	_anchor = group_keys.get(g, null)


## The sample: its own choice, nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if (P.SCENES.has(at) or P.ROUTES.has(at)) else "a1_side"
	group = group_of(scene)
	want = String(P.row_of(scene).get("want", P07AndreusOpener.C_FIGHT)) if group != GROUP_MAP else ""
	result = {}
	if go_key != null:
		go_key.text = tx("k_walk") if group == GROUP_MAP else tx("k_go")
	_refresh()
	_keep_left = 0
	_anchor = scene_keys.get(scene, null)


func pick_want(w: String) -> void:
	if _closed or not (w in wants_of(group)):
		return
	want = w
	result = {}
	_refresh()
	_anchor = want_keys.get(w, null)


## The cards held for this choice: the sample's own plus what the choice needs
func held() -> Array[String]:
	var out := P.held_of(scene)
	if want == P07AndreusOpener.C_RUSH and not out.has(P07AndreusOpener.RUSH):
		out.append(P07AndreusOpener.RUSH)
	if want == P07AndreusOpener.C_FEINT and not out.has(P07AndreusOpener.FEINT):
		out.append(P07AndreusOpener.FEINT)
	return out


## [Fight both] / [Walk it]
func go() -> Dictionary:
	if _closed:
		return {}
	if group == GROUP_MAP:
		result = P.route(scene)
	else:
		var h := held()
		result = {"mine": P.play(scene, P.SEED, {"want": want, "held": h}),
			"plain": P.play(scene, P.SEED, {"want": P07AndreusOpener.C_FIGHT, "held": h})}
	_refresh()
	return result


func restart() -> void:
	if _closed:
		return
	pick_scene(scene)


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return "%.1f" % StatMath.to_float(fp)


static func card_names(ids: Array) -> String:
	var out: PackedStringArray = []
	for id in ids:
		out.append(tx("c_" + String(id)))
	return tx("f_none") if out.is_empty() else ("、" if UiText.lang == "zh" else ", ").join(out)


## The name of item key [param k] ("a", "b", "e1", "e2") in this sample
func item_name(k: String) -> String:
	var row := P.row_of(scene)
	var id := P.CLUB
	if k == "b":
		id = P.BORROW
	elif k.begins_with("e"):
		var foes: Array = row.get("foe", P.FOE_DEFAULT)
		var i := int(k.substr(1)) - 1
		if i >= 0 and i < foes.size():
			id = StringName(String((foes[i] as Dictionary)["def"]))
	var d := P.items().get_def(id)
	return Names.of(d) if d != null else k


static func _cd_of(d: ItemDef) -> float:
	for r in d.combat.rules:
		if (r as AbilityRule).cadence is CooldownCadence:
			return ((r as AbilityRule).cadence as CooldownCadence).seconds
	return 0.0


static func _cost_of(d: ItemDef) -> float:
	for r in d.combat.rules:
		for c in (r as AbilityRule).costs:
			if c is ResourceCost:
				return (c as ResourceCost).amount
	return 0.0


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	if group == GROUP_MAP:
		return out
	var row := P.row_of(scene)
	var base := P.baseline_of(row)
	out.append(tx("f_me") % [num(StatMath.from_float(float(base.base_stats.get("max_hp", 0.0)))),
		num(StatMath.from_float(float(base.base_stats.get("max_stamina", 0.0)))), num(StatMath.from_float(float(base.base_stats.get("regen_stamina", 0.0))))])
	var club := P.items().get_def(P.CLUB)
	out.append(tx("f_weapon") % [Names.of(club), num(StatMath.from_float(float(club.combat.base_stats.get("damage", 0.0)))),
		num(StatMath.from_float(_cd_of(club))), num(StatMath.from_float(_cost_of(club)))])
	if row.has("b"):
		var b: Dictionary = row["b"]
		out.append(tx("f_second") % [item_name("b"), num(StatMath.from_float(float(b["dmg"]))), num(StatMath.from_float(float(b["cd"]))),
			num(StatMath.from_float(float(b["cost"])))])
	out.append(tx("f_foe") % num(StatMath.from_float(float(row.get("hp", P.FOE_HP)))))
	var i := 0
	for w in (row.get("foe", P.FOE_DEFAULT) as Array):
		i += 1
		var nums := w as Dictionary
		var d := P.borrowed(StringName(String(nums["def"])), nums)
		var dmg := num(StatMath.from_float(float(d.combat.base_stats.get("damage", 0.0))))
		var line := tx("f_foe_real" if String(nums["def"]) == String(P.AXE) else "f_foe_w") % [item_name("e%d" % i), dmg, num(StatMath.from_float(_cd_of(d)))]
		if int(nums.get("segs", 1)) > 1:
			line += tx("f_segs")
		out.append(line)
	if bool(row.get("hide", false)):
		out.append(tx("f_hide") % num(StatMath.from_float(P.HIDE_CAP)))
	if row.has("extra"):
		out.append(tx("f_extra") % secs(StatMath.from_float(float(row["extra"]))))
	if row.has("heal"):
		out.append(tx("f_heal") % [num(StatMath.from_float(P.HEAL)), secs(StatMath.from_float(float(row["heal"])))] if UiText.lang == "en"
			else tx("f_heal") % [secs(StatMath.from_float(float(row["heal"]))), num(StatMath.from_float(P.HEAL))])
	if int(row.get("marks", 0)) > 0:
		out.append(tx("f_marks") % int(row["marks"]))
	out.append(tx("f_held") % card_names(held()))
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


## The plan line of [param r]'s fight
static func plan_line(r: Dictionary) -> String:
	var p: Dictionary = r["plan"]
	if String(p["why"]) != "":
		return tx("v_refused") % tx("p_" + String(p["why"]))
	if bool(p["ambush"]):
		return tx("v_plan") % (tx("v_ambush") % [int(p["pct"]), int(p["marks"])])
	return tx("v_plan") % tx("v_fight")


## Side by side: [[row, plain, mine], ...]
func table_rows() -> Array:
	var a: Dictionary = result["plain"]
	var b: Dictionary = result["mine"]
	var rows: Array = []
	rows.append([tx("row_foe"), num(int(a["foe_max"])), num(int(b["foe_max"]))])
	rows.append([tx("row_use"), tx("c_times") % int(a["plan"]["use"]), tx("c_times") % int(b["plan"]["use"])])
	rows.append([tx("row_first"), _first(a), _first(b)])
	rows.append([tx("row_hit"), _first_hit(a), _first_hit(b)])
	rows.append([tx("row_taken"), _taken(a), _taken(b)])
	rows.append([tx("row_prep"), _prep(a), _prep(b)])
	rows.append([tx("row_dealt") % num(StatMath.from_float(DEALT_SEC)), num(dealt(a)), num(dealt(b))])
	return rows


static func _first(r: Dictionary) -> String:
	return tx("c_sec") % secs(int(r["first"]["a"])) if (r["first"] as Dictionary).has("a") else tx("c_dash")


static func _first_hit(r: Dictionary) -> String:
	for h in r["hits"]:
		if String((h as Dictionary)["key"]) == "a" and not _extra_at(r, int((h as Dictionary)["t"])):
			return num(int((h as Dictionary)["raw"]))
	return tx("c_dash")


## Whether your club fired as an extra at [param t] (its hit is not the autonomous one)
static func _extra_at(r: Dictionary, t: int) -> bool:
	for f in r["fires"]:
		if int((f as Array)[0]) == t and String((f as Array)[1]) == "a" and String((f as Array)[2]) == String(RuleEngine.KIND_EXTRA):
			return true
	return false


static func _taken(r: Dictionary) -> String:
	for h in r["taken"]:
		var hit := h as Dictionary
		if int(hit["route"]) != DamagePacket.Route.ATTACK:
			continue
		if int(hit["amount"]) > 0:
			return tx("c_lost") % num(int(hit["amount"]))
		return tx("c_nolost") % num(int(hit["raw"]))
	return tx("c_dash")


static func _prep(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for l in r["lines"]:
		if String((l as Dictionary)["act"]) == P07AndreusOpenerEffect.A_PREP:
			parts.append("+%d" % int((l as Dictionary)["bonus"]))
	return tx("c_dash") if parts.is_empty() else " ".join(parts)


## What your hits took off the foe in the first [constant DEALT_SEC] s (Health and armour)
static func dealt(r: Dictionary) -> int:
	var sum := 0
	for h in r["hits"]:
		var hit := h as Dictionary
		if int(hit["t"]) <= StatMath.from_float(DEALT_SEC):
			sum += int(hit["amount"]) + int(hit["absorbed"])
	return sum


## Your fight by time, in words
func time_lines() -> Array[String]:
	var out: Array[String] = []
	for row in time_rows():
		out.append(String(row[0]))
	return out


## [[text, warn], ...]: warn = a miss (short of stamina, a failed feint, a lost hold)
func time_rows() -> Array:
	var r: Dictionary = result["mine"]
	var out: Array = []
	var cut := StatMath.from_float(SHOW_SEC)
	for raw in r["order"]:
		var o := raw as Dictionary
		if int(o["t"]) > cut:
			break
		var line := _line(o)
		if line == "":
			continue
		var warn := String(o["what"]) == "skip" or (String(o["what"]) == "line"
			and String(o.get("act", "")) in [P07AndreusOpenerEffect.A_FAIL, P07AndreusOpenerEffect.A_LAPSE, P07AndreusOpenerEffect.A_CLOSED])
		out.append([line, warn])
	return out


func _line(o: Dictionary) -> String:
	var t := secs(int(o["t"]))
	match String(o["what"]):
		"fire":
			if int(o["side"]) == 1:
				return tx("l_foe_fire") % [t, item_name(String(o["key"]))]
			if String(o["kind"]) == String(RuleEngine.KIND_EXTRA):
				return tx("l_extra") % [t, item_name(String(o["key"]))]
			return tx("l_fire") % [t, item_name(String(o["key"])), num(int(o["cost"]))]
		"skip":
			return tx("l_skip") % [t, item_name(String(o["key"]))] if int(o["side"]) == 0 else ""
		"heal":
			return tx("l_heal") % [t, num(int(o["amount"]))]
		"hit":
			if int(o["side"]) == 0:
				if bool(o["cancelled"]):
					return tx("l_hit_off")
				return tx("l_hit") % [num(int(o["raw"])), num(int(o["amount"]) + int(o["absorbed"]))]
			if String(o["key"]) == "dot":
				return tx("l_dot") % [t, num(int(o["amount"]))]
			if int(o["amount"]) > 0:
				return tx("l_taken") % [num(int(o["raw"])), num(int(o["amount"]))]
			return tx("l_taken_off") % num(int(o["raw"]))
		"line":
			return _act(o, t)
	return ""


func _act(o: Dictionary, t: String) -> String:
	var who := item_name(String(o.get("uid_key", "a")))
	match String(o["act"]):
		P07AndreusOpenerEffect.A_RUSH:
			return tx("l_rush") % [tx("l_start"), who, secs(int(o["from"])), secs(int(o["to"]))]
		P07AndreusOpenerEffect.A_HOLD:
			return tx("l_hold") % [tx("l_start"), who, secs(int(o["until"])), secs(int(o["natural"]))]
		P07AndreusOpenerEffect.A_CLOSED:
			return tx("l_closed") % [tx("l_start"), tx("c_" + String(o["card"])), tx("x_" + String(o["why"]))]
		P07AndreusOpenerEffect.A_GO:
			return tx("l_go_safe" if bool(o["safe"]) else "l_go_hurt") % [t, who]
		P07AndreusOpenerEffect.A_HIT:
			return tx("l_feint_late" if String(o["by"]) == P07AndreusOpenerEffect.BY_TIME else "l_feint_hit") % int(o["bonus"])
		P07AndreusOpenerEffect.A_PREP:
			return tx("l_prep") % [int(o["n"]), int(o["bonus"])]
		P07AndreusOpenerEffect.A_PREP_END:
			if String(o["why"]) == P07AndreusOpenerEffect.E_DONE:
				return tx("l_prep_done") % t
			return tx("l_prep_end") % [t, tx("y_" + String(o["why"])), int(o["left"])]
		P07AndreusOpenerEffect.A_FAIL:
			if String(o["why"]) == P07AndreusOpenerEffect.F_SHORT:
				return tx("l_fail_short") % [t, tx("x_" + String(o.get("short", "stamina")))]
			return tx("l_fail_nohit") % t
		P07AndreusOpenerEffect.A_LAPSE:
			return tx("l_lapse")
		P07AndreusOpenerEffect.A_UNDO:
			return tx("l_undo") % [int(o["prep"]), int(o["feint"])]
	return ""


## Name of a map point
static func point_name(id: int) -> String:
	var names := {P.S: "S", P.L: "L", P.R: "R", P.B: "B", P.J: "J", P.C: "C", P.E: "E", P.U: "U", P.V: "V", P.K: "K"}
	return tx("m_" + String(names.get(id, "S")))


## The walk in words
func walk_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in result["steps"]:
		var s := raw as Dictionary
		var at := point_name(int(s["at"]))
		match String(s["why"]):
			"":
				var added: Array = s["added"]
				if added.is_empty():
					out.append(tx("w_none") % at)
				for a in added:
					out.append(tx("w_added") % [at, point_name(int((a as Array)[0])), at])
				for k in s["skipped"]:
					var why := String((k as Array)[1])
					if why in ["unknown", "visited", "full"]:
						out.append(tx("w_skip_" + why) % point_name(int((k as Array)[0])))
			"seen":
				out.append(tx("w_seen") % at)
			_:
				out.append(tx("w_structure") % at)
		if s.has("chapter_cleared"):
			out.append(tx("w_chapter") % int(s["chapter_cleared"]))
	for c in result["cleared"]:
		out.append(tx("w_cleared") % [point_name(int((c as Array)[0])), tx("z_" + String((c as Array)[1]))])
	return out


func view_lines() -> Array[String]:
	var out: Array[String] = []
	var v: Array = result["view"]
	if v.is_empty():
		out.append(tx("w_view_none"))
	for raw in v:
		var row := raw as Dictionary
		out.append(tx("w_view") % [point_name(int(row["at"])), (row["from"] as Array).size(), int(row["pct"]), int(row["rush_pct"])])
	return out


func fight_lines() -> Array[String]:
	var out: Array[String] = []
	var f: Dictionary = result["fight"]
	if f.is_empty():
		return out
	if f.has("hunter"):
		out.append(tx("w_hunter"))
	var at := point_name(int(f["at"]))
	var p: Dictionary = f["plan"]
	if String(f["kind"]) != P07AndreusOpener.F_NORMAL:
		out.append(tx("w_no_marks") % at)
	if String(p["why"]) != "":
		out.append(tx("v_refused") % tx("p_" + String(p["why"])))
	elif bool(p["ambush"]):
		var line := tx("w_fight") % [at, num(int(f["foe_full"])), num(int(f["foe_max"])), int(p["pct"]), int(f["enter"]["used"])]
		if String(p.get("want", "")) == P07AndreusOpener.C_RUSH:
			line += tx("w_rush") % secs(int((f["first"] as Dictionary).get("a", 0)))
		out.append(line)
	elif String(p.get("want", "")) == P07AndreusOpener.C_FEINT:
		out.append(tx("w_feint") % [at, num(int(f["foe_max"])), int(f["enter"]["cleared"])])
	else:
		out.append(tx("w_plain") % [at, num(int(f["foe_max"])), int(f["enter"]["cleared"])])
	return out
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
	var flow := UiTheme.hflow(6)
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


## QA-Faithless-Scout (ruling 2026-12-16): this window's chips only, not the stone theme. A chosen chip reads in light
## ink on its dark stone; every chip takes keyboard focus and shows a gold ring then
func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb) as StoneChip
	b.set_pressed_no_signal(on)
	b.set_state_ink("on", INK)
	b.focus_ring(GOLD)
	flow.add_child(b)
	return b


## The chips the list shows now: "g<group>", "s<sample>", "w<choice>"
func chips() -> Dictionary:
	var out := {}
	for g in group_keys:
		out["g" + String(g)] = group_keys[g]
	for s in scene_keys:
		out["s" + String(s)] = scene_keys[s]
	for w in want_keys:
		out["w" + String(w)] = want_keys[w]
	for k in out.keys():
		if not is_instance_valid(out[k]) or not (out[k] is StoneChip):
			out.erase(k)
	return out


func _refresh_list() -> void:
	_clear(_list)
	group_keys.clear()
	scene_keys.clear()
	want_keys.clear()
	_line_in(_list, tx("g_group"), 17, GOLD)
	var groups := _flow(_list, "Groups")
	for g in GROUPS:
		var at := g
		group_keys[g] = _chip(groups, tx("grp_" + g), g == group, func(): pick_group(at))
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in scenes_of(group):
		var at := s
		scene_keys[s] = _chip(samples, tx("s_" + s), s == scene, func(): pick_scene(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	if group != GROUP_MAP:
		_line_in(_list, tx("g_choice"), 17, GOLD)
		var ck := _flow(_list, "Choice")
		for w in wants_of(group):
			var at: String = w
			want_keys[w] = _chip(ck, tx("k_" + w), w == want, func(): pick_want(at))
	for id in P07AndreusOpener.IDS:
		_line_in(_list, tx("r_" + id), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	map_view = null
	if group == GROUP_MAP:
		_refresh_map()
		return
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	_line_in(_right, plan_line(result["mine"]), 16, GOLD)
	_grid = UiTheme.grid(3, 8)
	_grid.name = "Table"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_grid)
	var head_mine := tx("h_mine") % tx("k_" + want)
	for cell in [["", DIM], [tx("h_plain"), GOLD], [head_mine, GOLD]]:
		_cell(String(cell[0]), cell[1] as Color, 15)
	for row in table_rows():
		_cell(String(row[0]), DIM, 15)
		_cell(String(row[1]), INK, 15)
		_cell(String(row[2]), INK, 15)
	_line_in(_right, tx("g_time") % num(StatMath.from_float(SHOW_SEC)), 16, GOLD)
	for row in time_rows():
		_line_in(_right, String(row[0]), 15, RED if bool(row[1]) else INK)


func _refresh_map() -> void:
	map_view = RouteMap.new()
	map_view.name = "Map"
	map_view.custom_minimum_size = MAP_SIZE
	(map_view as RouteMap).setup(scene, result)
	_right.add_child(map_view)
	if result.is_empty():
		_line_in(_right, tx("e_walk"), 16, INK)
		return
	for line in view_lines():
		_line_in(_right, line, 16, GOLD)
	_line_in(_right, tx("g_walk"), 16, GOLD)
	for line in walk_lines():
		_line_in(_right, line, 15, INK)
	for line in fight_lines():
		_line_in(_right, line, 16, GOLD)


func _cell(text: String, ink: Color, px: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = text
	_grid.add_child(label)
	return label


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
	_refresh_list()
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()     # the list is built again: the focus stays on the same chip
	_refresh_right()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0     # results start at the top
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


## The small map: points, roads, the walked way, marked sides (gold arrows into the point) and the expected cut
class RouteMap extends Control:
	var route_id := ""
	var walk: Array = []
	var marks: Array = []
	var unknown: Array = []
	var labels: Dictionary = {}

	func setup(rid: String, res: Dictionary) -> void:
		route_id = rid
		var r: Dictionary = P.ROUTES.get(rid, {})
		walk = [P.S]
		walk.append_array(r.get("walk", []) as Array)
		marks = (res.get("view", []) as Array).duplicate()
		unknown = (r.get("unknown", []) as Array).duplicate() if res.is_empty() else []
		for p in P.MAP_POINTS:
			var id := int(p[0])
			var l := Label.new()
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UiTheme.label(l, 13, P07AndreusOpenerWindow.INK)
			l.text = P07AndreusOpenerWindow.point_name(id) if not unknown.has(id) else P07AndreusOpenerWindow.tx("m_hidden")
			l.size = Vector2(110, 20)
			add_child(l)
			labels[id] = l
		for m in marks:
			var row := m as Dictionary
			var l := Label.new()
			l.name = "Cut%d" % int(row["at"])
			UiTheme.label(l, 14, P07AndreusOpenerWindow.GOLD)
			l.text = P07AndreusOpenerWindow.tx("m_cut") % int(row["pct"])
			l.size = Vector2(80, 20)
			add_child(l)
			labels["cut%d" % int(row["at"])] = l
		resized.connect(_place)
		_place()

	func at(id: int) -> Vector2:
		var p: Vector2 = P.MAP_AT.get(id, Vector2.ZERO)
		var cell := Vector2((size.x - 210.0) / 2.0, (size.y - 52.0) / 4.0)     # room on the right for the cut, below for the names
		return Vector2(60.0 + p.x * cell.x, 14.0 + p.y * cell.y)

	func _place() -> void:
		for id in labels:
			var l := labels[id] as Label
			if id is int:
				l.position = at(int(id)) + Vector2(-55, 9)
			else:
				var b := int(String(id).substr(3))
				l.position = at(b) + Vector2(14, -22)
		queue_redraw()

	func _draw() -> void:
		var dim := P07AndreusOpenerWindow.DIM
		var gold := P07AndreusOpenerWindow.GOLD
		for e in P.MAP_EDGES:
			draw_line(at(int(e[0])), at(int(e[1])), Color(dim, 0.55), 2.0)
		for i in range(1, walk.size()):
			draw_line(at(int(walk[i - 1])), at(int(walk[i])), Color(0.55, 0.78, 0.92, 0.9), 4.0)
		for m in marks:
			var row := m as Dictionary
			for f in row["from"]:
				var a := at(int(f))
				var b := at(int(row["at"]))
				var d := (b - a).normalized()
				var tip := b - d * 11.0
				draw_line(a + d * 11.0, tip, gold, 3.0)
				var side := Vector2(-d.y, d.x) * 6.0
				draw_colored_polygon(PackedVector2Array([tip, tip - d * 10.0 + side, tip - d * 10.0 - side]), gold)
		for p in P.MAP_POINTS:
			var id := int(p[0])
			var c := Color("6f8a6a")
			if P07AndreusOpener.FIGHT_TYPES.has(p[1] as StringName):
				c = Color("a65c4a")
			elif MapNodeTypes.STRUCTURAL.has(p[1] as StringName):
				c = Color("6a6f86")
			if id == P.V:
				c = c.darkened(0.45)
			draw_circle(at(id), 9.0, c)
			draw_arc(at(id), 9.0, 0.0, TAU, 24, dim, 1.5)
