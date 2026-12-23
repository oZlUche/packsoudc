## P07-1C demo window: the trial window ([LayoutTrialWindow]: drag, wheel rotate, right-click cancel,
## hover candidates, undo) over [P07EarthDemo]'s two sandboxes, switched by two tabs:
## - free trial: lent shields (badge), rule toggle original / trial, beneficiary outlined on the board,
##   own block and extra block apart, the original-vs-trial comparison; never sends a discovery.
## - simulated run: the practice save (badge), explicit simulated settle / next pick / accept / skip /
##   defeat-restart, preference toggle only after discovery. Discovery is never a button effect.
## P07-1G hints, only on demand: a click on a shield (no drag) picks it as the source and shows its
## conditions and state from the 1A preview; "what's missing" names only the current gap; "show a layout"
## outlines one legal one-move layout (another / hide). Hints never move, undo, report or discover; a
## layout change folds the example, the rest follows the board. Pure reads: [P07EarthHints].
## Opened by tools/p07/earth_demo.gd (both routes), and since P07-1K by the pantheon's single-shield free trial
## ([EarthTrialWindow], key "try two shields") with [member free_only]: the free trial alone, no route tabs, no
## simulated run, settle, draw, preference or discovery keys; that window comes back when this one goes.
## P07-1O, free trial only: an optional question the player opens with "try a goal" (never on its own, no timer,
## no step limit, nothing locked, nothing recorded): can shield B get a little more protection, and where does it
## come from? A and B are marked on the board; the answer reads the committed layout only ([P07EarthChallenge],
## a pure read of the 1A preview and the block numbers) and says in place how much A gives up and B gains.
## Opening it starts from the layout on show and picks A for the 1G hints; folding it goes back to the plain trial.
## Demo text lives in [constant TEXT]; UiText.t returns an unknown key as is, so the base class shows those
## strings unchanged.
class_name P07EarthDemoWindow
extends "res://ui/game/layout_trial_window.gd"

const FREE := 0
const SIM := 1
const REPORT_TOP := 124.0
## P07-1K free-only (pantheon) mode: no route tabs, so the report starts where they were
const REPORT_TOP_FREE := 72.0

const TEXT := {
	"title": {"zh": "大地 · 双盾试摆演示（借用 · 演示）", "en": "Earth · two-shield trial demo (lent · demo)"},
	# P07-1K free-only mode, opened from the pantheon's single-shield trial
	"title_pair": {"zh": "大地 · 再借一面盾（借用 · 免费 · 无奖励）", "en": "Earth · Try two shields (lent · free · no rewards)"},
	"lead_pair": {"zh": "另开的一份试摆：两面盾都是借来的，免费、没有奖励，不进背包、不进存档，也不会算作发现。按「返回」或退出键回到刚才的单盾。",
		"en": "A separate trial: both shields are lent. Free, no rewards, not your items, not saved, never counted as a discovery. Back or Esc returns to the single shield you left."},
	"bench": {"zh": "暂存（拖出棋盘的盾在这里）", "en": "Set aside (shields dragged off the board)"},
	"tab_free": {"zh": "免费试摆", "en": "Free trial"},
	"tab_sim": {"zh": "模拟远征", "en": "Simulated run"},
	"rule_key": {"zh": "试用：分担守护", "en": "Trial: share the guard"},
	"badge_free": {"zh": "借", "en": "L"},
	"badge_sim": {"zh": "模", "en": "S"},
	"gets": {"zh": "受益", "en": "gets"},
	"lead_free": {"zh": "借用演示：两面盾都是借来的，只在这扇窗里摆。不进背包、不进存档，也不会算作发现。",
		"en": "Lent demo: both shields are lent and only live in this window. Not your items, not saved, never counted as a discovery."},
	"rule_orig": {"zh": "规则：原规则（支柱给自己 +1，给贴着的一面盾 +1）", "en": "Rule: original (a pillar gives itself +1 and one touching shield +1)"},
	"rule_trial": {"zh": "规则：试用「分担守护」（支柱把自己那 +1 也交给同一面邻盾，总数不变）",
		"en": "Rule: trial \"share the guard\" (the pillar also hands its own +1 to that same neighbour; total unchanged)"},
	"tag_lent": {"zh": "借用", "en": "lent"},
	"tag_sim": {"zh": "模拟", "en": "simulated"},
	"tag_layer": {"zh": "大地守护", "en": "earth guard"},
	"block": {"zh": "本体格挡 %s   额外 %s   合计 %s", "en": "Own block %s   extra %s   total %s"},
	"benefit": {"zh": "受益：%s，额外 %s", "en": "Gets it: %s, extra %s"},
	"compare": {"zh": "对照：原规则 %s → 试用 %s", "en": "Compare: original %s → trial %s"},
	"why_unknown_source": {"zh": "%s 不在棋盘上，没有守护可分", "en": "%s is off the board: no guard to share"},
	"why_ground": {"zh": "%s 在大地：只给自己 +2，不传给别的盾", "en": "%s is on ground: it gives itself +2 and passes nothing on"},
	"why_dome": {"zh": "%s 在穹顶：大地守护在这里不起作用", "en": "%s is in the dome: the earth guard does nothing there"},
	"why_no_neighbour": {"zh": "%s 是支柱，但没有贴着另一面参战的盾", "en": "%s is a pillar but touches no other fighting shield"},
	"why_other": {"zh": "这一处没有可分担的守护", "en": "Nothing to share here"},
	"note_free": {"zh": "撤销、重置、关窗都只丢掉这份借用布局；这里不会发现任何东西。", "en": "Undo, reset and closing only drop this lent layout; nothing here counts toward a discovery."},
	"lead_sim": {"zh": "模拟远征（演练档）：下面的战斗、选牌、战败都是模拟事件，只记在这份演练档里，关窗即销毁。",
		"en": "Simulated run (practice save): battles, picks and defeats here are simulated events kept only in this practice save; closing the window destroys it."},
	"run": {"zh": "第 %d 趟 · 本趟附加选项：%s", "en": "Run %d · extra option this run: %s"},
	"extra_on": {"zh": "分担守护（已加入）", "en": "share the guard (joined)"},
	"extra_off": {"zh": "无", "en": "none"},
	"found_no": {"zh": "发现：还没有", "en": "Discovery: not yet"},
	"found_yes": {"zh": "发现：已发现「分担守护」 · 下一趟：%s", "en": "Discovery: \"share the guard\" found · next run: %s"},
	"pref_on": {"zh": "加入", "en": "join"},
	"pref_off": {"zh": "关闭", "en": "off"},
	"st_wait": {"zh": "还没有邻盾受益过", "en": "No neighbour has benefited yet"},
	"st_offerable": {"zh": "邻盾受益过：之后的选牌可能出现试用选项", "en": "A neighbour has benefited: a later pick may offer the trial"},
	"st_offer": {"zh": "选牌：出现试用选项，可以接受或跳过", "en": "Pick: the trial is offered; accept or skip"},
	"st_trial": {"zh": "本趟已接受试用：结算按试用规则", "en": "Trial accepted this run: settles use the trial rule"},
	"next_send": {"zh": "下一次模拟战斗结算会发送：%s", "en": "The next simulated settle sends: %s"},
	"send_normal": {"zh": "普通传递，%s 实得 +%d", "en": "normal transfer, %s really gets +%d"},
	"send_trial": {"zh": "试用传递，%s 比原规则多 +%d", "en": "trial transfer, %s gets +%d over the original rule"},
	"send_self": {"zh": "只给了自己（不算）", "en": "itself only (does not count)"},
	"recent": {"zh": "最近的模拟事件：", "en": "Recent simulated events:"},
	"row": {"zh": "模拟 · %s → %s", "en": "Sim · %s → %s"},
	"note_sim": {"zh": "演练档的盾是它自己的模拟装备；结算只在这里重放，不进正式选牌和存档。",
		"en": "The practice save's shields are its own simulated kit; settles replay only here, never in real picks or saves."},
	"b_settle": {"zh": "模拟战斗结算", "en": "Simulate battle settle"},
	"b_pick": {"zh": "下一次选牌", "en": "Next pick"},
	"b_accept": {"zh": "接受试用", "en": "Accept trial"},
	"b_skip": {"zh": "跳过", "en": "Skip"},
	"b_defeat": {"zh": "战败重开", "en": "Defeat, restart"},
	"b_prefer": {"zh": "下一趟加入试用", "en": "Join trial next run"},
	"k_run_start": {"zh": "出发", "en": "set out"},
	"k_run_end": {"zh": "战败", "en": "defeat"},
	"k_transfer": {"zh": "战斗结算", "en": "battle settle"},
	"k_pick_window": {"zh": "选牌", "en": "pick"},
	"k_accept": {"zh": "接受", "en": "accept"},
	"k_skip": {"zh": "跳过", "en": "skip"},
	"k_set_prefer": {"zh": "设置下一趟", "en": "next-run setting"},
	"r_offerable": {"zh": "记下：之后可出现试用", "en": "noted: may offer later"},
	"r_discovered": {"zh": "发现「分担守护」", "en": "discovered \"share the guard\""},
	"r_self_only": {"zh": "只给自己，不算", "en": "itself only, not counted"},
	"r_no_gain": {"zh": "没有增益，不算", "en": "no gain, not counted"},
	"r_offer": {"zh": "出现试用选项", "en": "trial offered"},
	"r_no_offer": {"zh": "没有试用选项", "en": "no offer"},
	"r_accepted": {"zh": "已接受试用", "en": "trial accepted"},
	"r_skipped": {"zh": "已跳过", "en": "skipped"},
	"r_stale_window": {"zh": "选项已过", "en": "offer gone"},
	"r_prefer_set": {"zh": "已设置", "en": "set"},
	"r_run_started": {"zh": "开始", "en": "started"},
	"r_run_ended": {"zh": "本趟结束", "en": "run over"},
	"r_already_discovered": {"zh": "已经发现过", "en": "already found"},
	"r_already_accepted": {"zh": "已经接受过", "en": "already accepted"},
	"r_not_accepted": {"zh": "没接受试用", "en": "trial not accepted"},
	"r_not_discovered": {"zh": "还没发现", "en": "not found yet"},
	"r_duplicate": {"zh": "重复", "en": "duplicate"},
	# P07-1G hints
	"k_gap": {"zh": "还差什么", "en": "What's missing"},
	"k_example": {"zh": "看一种摆法", "en": "Show a layout"},
	"k_next": {"zh": "换一个", "en": "Another"},
	"k_fold": {"zh": "收起", "en": "Hide"},
	"p_source": {"zh": "来源", "en": "src"},
	"p_example": {"zh": "示例", "en": "eg"},
	"h_pick": {"zh": "提示：点一下某面盾（不拖动），看它能不能把守护分出去", "en": "Hint: click a shield (no drag) to see whether it can share its guard"},
	"h_head": {"zh": "提示 · %s", "en": "Hint · %s"},
	"hs_no_layer": {"zh": "缺临时层：它没有大地守护，没有可分的", "en": "No temporary layer: it has no earth guard to share"},
	"hs_benched": {"zh": "未参战：它不出战，守护不生效", "en": "Not fighting: it is benched, so its guard does nothing"},
	"hs_dormant": {"zh": "休眠：这场它不出手，守护不生效", "en": "Dormant: it sits this battle out, so its guard does nothing"},
	"hs_ground": {"zh": "贴边：它算大地，只给自己 +2，不往外传", "en": "On the edge: it counts as ground, gives itself +2 and passes nothing on"},
	"hs_dome": {"zh": "覆盖中心：它算穹顶，大地守护不起作用", "en": "Covers the centre: it counts as dome, the earth guard does nothing"},
	"hs_no_neighbour": {"zh": "支柱，但没有有效邻盾：只给自己 +1", "en": "A pillar without a valid neighbour: it gives itself +1 only"},
	"hs_unknown_source": {"zh": "不在棋盘上：没有守护可分", "en": "Off the board: no guard to share"},
	"hs_ready": {"zh": "已能传递：实际受益的是 %s", "en": "Can share now: %s is the one that receives"},
	"hs_other": {"zh": "这面盾的守护现在读不出来", "en": "This shield's guard cannot be read right now"},
	"hc_now": {"zh": "它的贡献：%s", "en": "Its contribution: %s"},
	"hc_none": {"zh": "无", "en": "none"},
	"hc_orig": {"zh": "原规则：%s", "en": "Original rule: %s"},
	"hc_share": {"zh": "开启分担：%s（%s 少 %d，%s 多 %d）", "en": "With sharing: %s (%s -%d, %s +%d)"},
	"hc_now_mark": {"zh": "（现在）", "en": " (now)"},
	"hg_head": {"zh": "还差什么：", "en": "What's missing:"},
	"hg_ready": {"zh": "什么也不差，已经能传", "en": "Nothing: it can already share"},
	"hg_off": {"zh": "它在暂存里，先放回棋盘", "en": "It is set aside: put it back on the board first"},
	"hg_no_layer": {"zh": "它没有大地守护，挪动解决不了", "en": "It has no earth guard; moving cannot fix that"},
	"hg_benched": {"zh": "它不出战，挪动解决不了", "en": "It is benched; moving cannot fix that"},
	"hg_dormant": {"zh": "它这场休眠，挪动解决不了", "en": "It is dormant this battle; moving cannot fix that"},
	"hg_edge": {"zh": "它有 %d 格在最外一圈，所以算大地", "en": "%d of its cells are on the outer ring, so it counts as ground"},
	"hg_edge_board": {"zh": "其中 %d 格贴着棋盘边", "en": "%d of them touch the board edge"},
	"hg_edge_hole": {"zh": "%d 格挨着缺格（缺格旁也算边）", "en": "%d touch a missing cell (cells next to a gap count as edge too)"},
	"hg_edge_fix": {"zh": "整面盾离开最外一圈、又不压中心，才算支柱", "en": "Off the outer ring and off the centre, it counts as a pillar"},
	"hg_centre": {"zh": "它压着中心的 %d 格（离边最远的那一圈），所以算穹顶", "en": "It covers %d centre cells (the ring farthest from the edge), so it counts as dome"},
	"hg_centre_fix": {"zh": "离开中心、又不碰最外一圈，才算支柱", "en": "Off the centre and off the outer ring, it counts as a pillar"},
	"hg_diagonal": {"zh": "它和 %s 只是对角相碰：要共用一条边才算贴着", "en": "It only meets %s corner to corner: they must share an edge"},
	"hg_cannot": {"zh": "贴着的 %s %s，接不了", "en": "The touching %s %s, so it cannot receive"},
	"hw_benched": {"zh": "不出战", "en": "is benched"},
	"hw_dormant": {"zh": "这场休眠", "en": "is dormant this battle"},
	"hw_not_shield": {"zh": "不是带格挡的盾", "en": "is not a shield with block"},
	"hg_none": {"zh": "没有能接的盾和它共用一条边（%s 离得远）", "en": "No shield that could receive shares an edge with it (%s is apart)"},
	"hg_aside": {"zh": "能接的 %s 在暂存里，放回棋盘、和它共边", "en": "%s, which could receive, is set aside: put it back sharing an edge"},
	"hg_alone": {"zh": "没有别的能接的盾，挪动解决不了", "en": "No other shield could receive; moving cannot fix that"},
	"hg_unknown": {"zh": "读不出差在哪", "en": "Cannot tell what is missing"},
	"he_show": {"zh": "示例 %d/%d：把 %s 挪到描出的位置（一步），%s 就能接到", "en": "Example %d/%d: move %s to the outlined spot (one move) and %s receives"},
	"he_place": {"zh": "示例 %d/%d：把 %s 放回描出的位置（一步），%s 就能接到", "en": "Example %d/%d: put %s back on the outlined spot (one move) and %s receives"},
	"he_note": {"zh": "示例不替你落子，照不照摆都行", "en": "The example moves nothing for you; follow it or not"},
	"he_none": {"zh": "本次没找到一步就成的摆法（不代表无解）", "en": "No one-move layout found this time (that does not mean there is none)"},
	# P07-1O optional goal (free trial only)
	"k_goal": {"zh": "试一试", "en": "Try a goal"},
	"k_again": {"zh": "再试一种摆法", "en": "Try another layout"},
	"g_head": {"zh": "试一试：能不能让 B 多拿一点防护？这点防护从哪来？", "en": "Try: can B get a little more protection? Where does it come from?"},
	"g_ab": {"zh": "A = %s（带大地守护），B = %s，棋盘上标着", "en": "A = %s (has the earth guard), B = %s, marked on the board"},
	"g_met": {"zh": "做到了。同一个摆法：%s 少 %d（额外格挡 %s → %s），%s 多 %d（额外格挡 %s → %s）",
		"en": "Done. Same layout: %s gives up %d (extra block %s → %s), %s gains %d (extra block %s → %s)"},
	"g_from": {"zh": "%s 多出的就是 %s 原来给自己的那份；%s 本体格挡 %d 没变，两面加起来也没变",
		"en": "What %s gains is the share %s used to keep; %s's own block stays %d and the two together stay the same"},
	"g_again": {"zh": "想再找一种摆法，可以点「再试一种摆法」，也可以接着随便摆", "en": "To find another layout press \"Try another layout\", or just keep moving"},
	"g_rule_off": {"zh": "还差一步：这个摆法 %s 已经能分给 %s，但现在是原规则。打开「%s」再看", "en": "One step left: in this layout %s can already share with %s, but the original rule is on. Turn on \"%s\" and look again"},
	"g_not_yet": {"zh": "还没有。%s：%s", "en": "Not yet. %s: %s"},
	"g_off": {"zh": "还没有：%s 在暂存里，先放回棋盘", "en": "Not yet: %s is set aside; put it back on the board"},
	"g_other": {"zh": "这个摆法读不出是谁给了谁", "en": "This layout does not show who gives what to whom"},
	"g_more": {"zh": "想知道差在哪，点「还差什么」；想看例子，点「看一种摆法」（不替你落子）", "en": "\"What's missing\" names the gap; \"Show a layout\" gives an example (it moves nothing for you)"},
	"g_drop": {"zh": "（放下之后再判断）", "en": "(judged once you drop it)"},
	"g_reset": {"zh": "回到开头的摆法，题目还在", "en": "Back to the starting layout; the goal is still open"},
}

var core: P07EarthDemo = null
var route := FREE
## P07-1K: free trial only (set before [method start]; the pantheon path)
var free_only := false
## P07-1K: called when this window's own close (title-bar X) is asked for, before it closes: the pantheon trial
## that opened it closes too. Back and Esc do not call it
var on_close_all := Callable()
## P07-T07: where this window was opened from ([constant FROM_PICKER] = the "what to try?" picker; "" = elsewhere)
const FROM_PICKER := "picker"
var came_from := ""
var _routes: Control = null
var tab_keys: Array[Button] = []
var reset_key: Button = null
var rule_key: Button = null
## Simulated-run keys by name: settle / pick / accept / skip / defeat / prefer
var sim_keys: Dictionary = {}
## The shield outlined as the beneficiary right now (EMPTY_UID = none)
var benefit_uid := GridInventory.EMPTY_UID
var _free_row: HFlowContainer = null
var _sim_row: HFlowContainer = null
var _mark: Control = null
## P07-1G: the shield the hints talk about (EMPTY_UID = none picked)
var hint_uid := GridInventory.EMPTY_UID
## P07-1G: "what's missing" open
var gap_open := false
## P07-1G: index of the example shown (-1 = none)
var example_at := -1
## P07-1G: hint keys by name: gap / example / next / fold
var hint_keys: Dictionary = {}
var _hint_row: HFlowContainer = null
var _examples: Array[Dictionary] = []
## the last "show a layout" found nothing on this layout
var _none := false
## layout the hints were last synced to; a change folds the example
var _sig := ""
## gap cells of the board on show (drawn only while "what's missing" is open)
var _gap_cells: Array = []
var _gap_theirs: Array = []
## P07-1O: the optional goal is open (free trial only; never kept across windows)
var goal_open := false
## P07-L1-06：这个入口允许开题（万神院双盾、1C 免费页 = 是；选牌借盾 = 否，见 [method EarthTrialBox.open_try]）
var allow_goal := true
var goal_key: Button = null
var again_key: Button = null
## the goal picked A as the hint source (folding the goal drops that pick)
var _goal_hint := false
var _shelf: Control = null


## Demo text in the current language
static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Open on [param host]; null when the shield is missing from content. [param only_free] = the pantheon path.
## [param p_from] (P07-T07, optional): [constant FROM_PICKER] = opened from the "what to try?" picker: the title reads
## 「大地 · 双盾试摆」 and the back key 「返回目标选单」 (acceptance.md#trial-bridge); "" keeps every other caller as it was
static func open(host: Node, items: ItemDatabase, tag: String = "demo", only_free := false, p_from := "") -> P07EarthDemoWindow:
	if host == null or not P07EarthDemo.available(items):
		return null
	var w := P07EarthDemoWindow.new()
	w.core = P07EarthDemo.new(items, tag)
	w.free_only = only_free
	w.came_from = p_from
	w.demo = true
	w.done_key = "earth_trial.back" if p_from != FROM_PICKER else P07PantheonTrials.tx("back_picker")     # UiText.t gives an unknown key back as it is
	host.add_child(w)
	w.start(w.core.free._run)
	return w


func _make_trial(_run_unused: RunState) -> Trial:
	return core.free


func _title_key() -> String:
	if came_from == FROM_PICKER:
		return P07PantheonTrials.tx("earth_tag")
	return tx("title_pair" if free_only else "title")


func _bench_key() -> String:
	return tx("bench")


func _more_controls(bg: Control) -> void:
	reset_key = UiTheme.make_stone_button(UiText.t("earth_trial.reset"), reset)
	controls.add_child(reset_key)
	controls.move_child(reset_key, 1)
	var tabs := UiTheme.hbox(10)
	tabs.name = "Routes"
	tabs.position = Vector2(682, 72)
	tabs.size = Vector2(470, 0)
	tabs.visible = not free_only
	bg.add_child(tabs)
	_routes = tabs
	close_requested.connect(_close_all)     # runs before the base class's own close
	for i in 2:
		var r := i
		var b := StoneChip.toggle(tx("tab_free" if i == FREE else "tab_sim"), func(): show_route(r))
		tab_keys.append(b)
		tabs.add_child(b)
	var scroll := _report.get_parent() as Control
	scroll.position = Vector2(682, _report_top())
	scroll.size = Vector2(475, 396)
	_free_row = _row(bg, "FreeKeys")
	rule_key = StoneChip.toggle(tx("rule_key"), _flip_rule)
	_free_row.add_child(rule_key)
	goal_key = StoneChip.toggle(tx("k_goal"), _flip_goal)
	_free_row.add_child(goal_key)
	_shelf = Control.new()     # P07-1O: "try another layout" waits here, out of the key row, while the goal is folded
	_shelf.name = "GoalShelf"
	_shelf.visible = false
	bg.add_child(_shelf)
	again_key = UiTheme.make_stone_button(tx("k_again"), try_again)
	_shelf.add_child(again_key)
	_sim_row = _row(bg, "SimKeys")
	for pair in [["settle", "b_settle", _settle], ["pick", "b_pick", _pick_card], ["accept", "b_accept", _accept],
			["skip", "b_skip", _skip], ["defeat", "b_defeat", _defeat]]:
		var b := UiTheme.make_stone_button(tx(pair[1]), pair[2])
		sim_keys[pair[0]] = b
		_sim_row.add_child(b)
	var pref := StoneChip.toggle(tx("b_prefer"), _flip_prefer)
	sim_keys["prefer"] = pref
	_sim_row.add_child(pref)
	_hint_row = _row(bg, "HintKeys")
	var g := StoneChip.toggle(tx("k_gap"), _flip_gap)
	hint_keys["gap"] = g
	_hint_row.add_child(g)
	for pair in [["example", "k_example", show_example], ["next", "k_next", next_example], ["fold", "k_fold", fold_hints]]:
		var k := UiTheme.make_stone_button(tx(pair[1]), pair[2])
		hint_keys[pair[0]] = k
		_hint_row.add_child(k)
	_mark = Control.new()
	_mark.name = "BenefitMark"
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(_mark)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.draw.connect(_draw_mark)
	_name_shields()
	_dress_route()


func _row(bg: Control, node_name: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = node_name
	row.position = Vector2(682, 530)
	row.size = Vector2(470, 0)
	bg.add_child(row)
	row.minimum_size_changed.connect(_place_rows)
	return row


## The visible key row sits on the bottom line of the undo / back row and the report fills the rest
## (large English text wraps the simulated-run keys to more lines)
func _place_rows() -> void:
	var row := _free_row if route == FREE else _sim_row
	if row == null or controls == null:
		return
	var bottom := controls.position.y + controls.get_combined_minimum_size().y
	var h := row.get_combined_minimum_size().y
	row.size.y = h
	row.position.y = bottom - h
	var top := row.position.y
	if _hint_row != null:     # P07-1G: the hint keys sit right above the route keys
		var hh := _hint_row.get_combined_minimum_size().y
		_hint_row.size.y = hh
		_hint_row.position.y = top - 8.0 - hh
		top = _hint_row.position.y
	(_report.get_parent() as Control).size.y = maxf(120.0, top - 8.0 - _report_top())


func _report_top() -> float:
	return REPORT_TOP_FREE if free_only else REPORT_TOP


## "Steel Round Shield A" / "... B" for both sandboxes
func _name_shields() -> void:
	for t in [core.free, core.practice]:
		var a := P07EarthDemo.guard_uid(t)
		var b := P07EarthDemo.other_uid(t)
		_names[a] = Names.of_item(t.item(a)) + " A"
		_names[b] = Names.of_item(t.item(b)) + " B"


func current() -> Trial:
	return core.free if route == FREE else core.practice


## Switch between the free trial and the simulated run (not while dragging; free-only stays on the free trial)
func show_route(r: int) -> void:
	if _uid != 0 or core == null or core.is_closed() or (free_only and r != FREE):
		_dress_route()
		return
	if r != FREE and goal_open:
		fold_goal()     # P07-L1-06：进模拟页不带入题目
	route = r
	trial = current()
	_run = trial._run
	if hint_uid != GridInventory.EMPTY_UID and not trial._items.has(hint_uid):
		_clear_hints()     # the other sandbox has its own shields
	_dress_route()
	_refresh()


func _dress_route() -> void:
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == route)
	_free_row.visible = route == FREE
	_sim_row.visible = route == SIM
	_place_rows()
	var badges := {}
	for uid in trial._items:
		badges[uid] = tx("badge_free" if route == FREE else "badge_sim")
	grid.badges = badges
	grid.queue_redraw()


func reset() -> void:
	if _uid != 0:
		return
	P07EarthDemo.reset_trial(trial)
	_refresh()


func _flip_rule() -> void:
	if _uid == 0:
		core.set_shared(not core.shared)
	_refresh()


#region simulated run keys
func _settle() -> void:
	_act(func(): return core.settle())


func _pick_card() -> void:
	_act(func(): return core.next_pick())


func _accept() -> void:
	_act(func(): return core.accept())


func _skip() -> void:
	_act(func(): return core.skip())


func _defeat() -> void:
	_act(func(): return core.defeat_restart().back())


func _flip_prefer() -> void:
	_act(func(): return core.set_prefer(not core.prefer()))


var _flash := ""


func _act(step: Callable) -> void:
	if _uid != 0 or core == null or core.is_closed() or route != SIM:
		_refresh()
		return
	_flash = _row_text(step.call())
	_refresh()
#endregion


func _refresh() -> void:
	_sync_hints()
	super._refresh()
	if core == null or core.is_closed():
		return
	_hint_keys_state()
	if _flash != "":
		_hint.text = _flash
		_flash = ""
	reset_key.disabled = trial._history.is_empty() and P07EarthDemo.at_start(trial)
	rule_key.set_pressed_no_signal(core.shared)
	goal_key.set_pressed_no_signal(goal_open)
	goal_key.visible = allow_goal     # P07-L1-06：不许开题的入口连键都不给
	var home: Node = _free_row if goal_open else _shelf
	if again_key.get_parent() != home:
		again_key.reparent(home, false)
	again_key.disabled = not bool(goal()["met"])
	var offered := core.offer_open()
	(sim_keys["pick"] as Button).disabled = offered
	(sim_keys["accept"] as Button).disabled = not offered
	(sim_keys["skip"] as Button).disabled = not offered
	var pref := sim_keys["prefer"] as Button
	pref.disabled = not core.discovered()
	pref.set_pressed_no_signal(core.prefer())


func _close() -> void:
	super._close()
	if core != null:
		core.close()


## P07-1K: the title-bar X of the pantheon two-shield trial closes the single-shield trial too
func _close_all() -> void:
	if on_close_all.is_valid():
		var then := on_close_all
		on_close_all = Callable()
		then.call()


#region report
func _rule_on() -> bool:
	return core.shared if route == FREE else core.trial_on()


func _shield_name(uid: int) -> String:
	var t := current()
	var tags: Array[String] = [tx("tag_lent" if route == FREE else "tag_sim")]
	if TempLayers.held(t.item(uid)):
		tags.append(tx("tag_layer"))
	return "%s（%s）" % [_name(uid), " · ".join(tags)] if UiText.lang == "zh" else "%s (%s)" % [_name(uid), ", ".join(tags)]


static func _plus(n: int) -> String:
	return "%+d" % n


## "a" when unchanged, else "a ↑ b" / "a ↓ b"
static func _pair(a: int, b: int, signed: bool) -> String:
	var f := func(n: int) -> String: return _plus(n) if signed else str(n)
	if a == b:
		return f.call(a)
	return "%s %s %s" % [f.call(a), "↑" if b > a else "↓", f.call(b)]


func describe(target: GridInventory) -> String:
	if core == null or core.is_closed():
		return ""
	var t := current()
	var a := P07EarthDemo.guard_uid(t)
	var b := P07EarthDemo.other_uid(t)
	var on := _rule_on()
	var now := P07EarthDemo.blocks(t.board, a, on)
	var next := P07EarthDemo.blocks(target, a, on)
	var s := P07EarthDemo.share(target, a, on)
	var reason := String(s["reason"])
	var moves := reason == P07EarthShare.REASON_SHARED or reason == P07EarthShare.REASON_DISABLED
	var roles := EarthHeaven.roles(target, true)
	grid.earth_roles = roles
	_set_benefit(int(s["target_uid"]) if moves else GridInventory.EMPTY_UID)
	var lines: Array[String] = []
	if _goal_on():     # P07-1O: the goal the player opened comes first
		_goal_lines(lines, target)
		lines.append("")
	if hint_uid != GridInventory.EMPTY_UID:     # P07-1G: hints the player asked for come first
		_hint_lines(lines, target)
		lines.append("")
	lines.append(tx(("lead_pair" if free_only else "lead_free") if route == FREE else "lead_sim"))
	if hint_uid == GridInventory.EMPTY_UID:
		lines.append("")
		_hint_lines(lines, target)
	if route == SIM:
		lines.append("")
		_sim_state(lines, target)
	lines.append("")
	lines.append(tx("rule_trial" if on else "rule_orig"))
	for uid in [a, b]:
		var role: StringName = roles.get(uid, &"")
		var where := UiText.t("tip.role_%s" % role) if role != &"" else UiText.t("earth_trial.off_board")
		lines.append("%s · %s" % [_shield_name(uid), where])
		if next.has(uid):
			var n: Dictionary = next[uid]
			var o: Dictionary = now.get(uid, n)
			lines.append("   " + tx("block") % [str(int(n["body"])), _pair(int(o["extra"]), int(n["extra"]), true), _pair(int(o["total"]), int(n["total"]), false)])
	lines.append("")
	if moves:
		var tgt := int(s["target_uid"])
		var got: Dictionary = s["after"] if reason == P07EarthShare.REASON_SHARED else s["before"]
		lines.append(tx("benefit") % [_name(tgt), _plus(int(got.get(tgt, 0)))])
		var orig := P07EarthDemo.blocks(target, a, false)
		var tri := P07EarthDemo.blocks(target, a, true)
		lines.append(tx("compare") % [_extras(orig, [a, tgt]), _extras(tri, [a, tgt])])
		var eff := P07EarthBlock.for_board(target, a, false)     # P07-L1-02：同一份借用布局交战斗侧取最高层
		if P07EarthBlock.ready(eff):
			lines.append(P07EarthBlock.tx("line_demo") % [int(eff["now"]["top"]), int(eff["after"]["top"])])
			lines.append(P07EarthBlock.tx("rule"))
	else:
		var why := "why_" + reason
		lines.append((tx(why) % _name(a)) if TEXT.has(why) else tx("why_other"))
	lines.append("")
	if route == SIM:
		_recent(lines)
		lines.append("\n" + tx("note_sim"))
	else:
		lines.append(tx("note_free"))
	return "\n".join(lines)


func _extras(table: Dictionary, uids: Array) -> String:
	var parts: Array[String] = []
	for uid in uids:
		parts.append("%s %s" % [_name(uid).right(1), _plus(int((table.get(uid, {"extra": 0}) as Dictionary)["extra"]))])
	return ("、" if UiText.lang == "zh" else ", ").join(parts)


func _sim_state(lines: Array[String], target: GridInventory) -> void:
	lines.append(tx("run") % [core.run_no, tx("extra_on" if core.run_extra else "extra_off")])
	if core.discovered():
		lines.append(tx("found_yes") % tx("pref_on" if core.prefer() else "pref_off"))
	else:
		lines.append(tx("found_no"))
		if core.offer_open():
			lines.append(tx("st_offer"))
		elif core.trial_on():
			lines.append(tx("st_trial"))
		else:
			lines.append(tx("st_offerable" if bool(core.save.get("offerable", false)) else "st_wait"))
	var p := core.battle_preview(target)
	var send := tx("send_self")
	if bool(p["to_other"]):
		var tgt := int((p["share"] as Dictionary)["target_uid"])
		send = tx("send_trial" if p["mode"] == "trial" else "send_normal") % [_name(tgt), int(p["gain"])]
	lines.append(tx("next_send") % send)


func _recent(lines: Array[String]) -> void:
	var rows := core.events
	var from := 0 if _expanded else maxi(0, rows.size() - 5)
	lines.append(tx("recent"))
	for i in range(from, rows.size()):
		lines.append(_row_text(rows[i]))


func _row_text(row: Dictionary) -> String:
	var k := "k_" + String(row.get("kind", ""))
	var r := "r_" + String(row.get("reason", ""))
	return tx("row") % [tx(k) if TEXT.has(k) else String(row.get("kind", "")), tx(r) if TEXT.has(r) else String(row.get("reason", ""))]
#endregion


#region beneficiary outline
func _set_benefit(uid: int) -> void:
	if benefit_uid != uid:
		benefit_uid = uid
	if _mark != null:
		_mark.queue_redraw()


func _draw_mark() -> void:
	if grid.inventory == null:
		return
	_draw_hints()
	_draw_goal()
	if benefit_uid == GridInventory.EMPTY_UID or not grid.inventory.has_item(benefit_uid):
		return
	var r := grid.item_rect(benefit_uid).grow(-3.0)
	_mark.draw_rect(r, UiPalette.GOOD, false, 3.0)
	_plate(r.position + Vector2(3.0, r.size.y - 21.0), tx("gets"), UiPalette.GOOD)


## A small filled label with dark text at [param at] (the overlay's own coordinates)
func _plate(at: Vector2, text: String, color: Color) -> void:
	var font := UiPalette.cjk_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0
	var plate := Rect2(at, Vector2(w, 18.0))
	_mark.draw_rect(plate, color, true)
	_mark.draw_string(font, plate.position + Vector2(4.0, 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("101216"))
#endregion


#region P07-1O optional goal
func _goal_on() -> bool:
	return goal_open and route == FREE and core != null and not core.is_closed()


## "Try a goal": open / fold the question (not while dragging)
func _flip_goal() -> void:
	if _uid == 0:
		if goal_open:
			fold_goal()
		else:
			open_goal()
	_refresh()


## Open the goal on the layout on show; A becomes the hint source when none is picked
func open_goal() -> void:
	if _uid != 0 or core == null or core.is_closed() or route != FREE or not allow_goal:
		return
	goal_open = true
	if hint_uid == GridInventory.EMPTY_UID:
		hint_uid = P07EarthDemo.guard_uid(trial)
		_goal_hint = true
	_refresh()
	_to_top()


## Fold the goal: the plain trial goes on (layout, rule and undo record as they are)
func fold_goal() -> void:
	if _uid != 0:
		return
	goal_open = false
	if _goal_hint and hint_uid == P07EarthDemo.guard_uid(trial):
		_clear_hints()
	_goal_hint = false
	_refresh()


## "Try another layout" (once met): back to the starting layout, the goal and the rule stay
func try_again() -> void:
	if _uid != 0 or not _goal_on() or not bool(goal()["met"]):
		return
	P07EarthDemo.reset_trial(trial)
	_flash = tx("g_reset")
	_refresh()
	_to_top()


## The goal on the committed free-trial layout ([P07EarthChallenge.evaluate])
func goal() -> Dictionary:
	if core == null or core.is_closed():
		return P07EarthChallenge.evaluate(null, GridInventory.EMPTY_UID, GridInventory.EMPTY_UID, false)
	var t := core.free
	return P07EarthChallenge.evaluate(t.board, P07EarthDemo.guard_uid(t), P07EarthDemo.other_uid(t), core.shared)


## The goal block: the question, who A and B are, then the answer or the gap first (examples only on request)
func _goal_lines(lines: Array[String], target: GridInventory) -> void:
	var g := goal()
	var a := int(g["a"])
	var b := int(g["b"])
	lines.append(tx("g_head"))
	lines.append(tx("g_ab") % [_name(a), _name(b)])
	match String(g["state"]):
		P07EarthChallenge.MET:
			var ae: Array = g["a_extra"]
			var be: Array = g["b_extra"]
			lines.append(tx("g_met") % [_name(a), int(g["loss"]), _plus(int(ae[0])), _plus(int(ae[1])), _name(b), int(g["gain"]), _plus(int(be[0])), _plus(int(be[1]))])
			lines.append(tx("g_from") % [_name(b), _name(a), _name(b), int((g["b_body"] as Array)[0])])
			lines.append(tx("g_again"))
		P07EarthChallenge.RULE_OFF:
			lines.append(tx("g_rule_off") % [_name(a), _name(b), tx("rule_key")])
		P07EarthChallenge.OFF_BOARD:
			var off: Array[String] = []
			for u in [a, b]:
				if not trial.board.has_item(u):
					off.append(_name(u))
			lines.append(tx("g_off") % ("、" if UiText.lang == "zh" else ", ").join(off))
		P07EarthChallenge.NOT_YET:
			var why := "hs_" + String(g["reason"])
			lines.append(tx("g_not_yet") % [_name(a), tx(why) if TEXT.has(why) else tx("hs_other")])
			if bool(P07EarthHints.gap(trial.board, {}, a, _spare(trial.board))["solvable"]):
				lines.append(tx("g_more"))
		_:
			lines.append(tx("g_other"))
	if target != trial.board and JSON.stringify(target.to_dict()) != JSON.stringify(trial.board.to_dict()):
		lines.append(tx("g_drop"))


## "A" / "B" on the two shields while the goal is open
func _draw_goal() -> void:
	if not _goal_on():
		return
	for pair in [[P07EarthDemo.guard_uid(trial), "A"], [P07EarthDemo.other_uid(trial), "B"]]:
		var uid: int = pair[0]
		if not grid.inventory.has_item(uid):
			continue
		var r := grid.item_rect(uid).grow(-1.0)
		var font := UiPalette.cjk_font()
		var w := font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0
		_plate(Vector2(r.end.x - w - 3.0, r.position.y + 3.0), String(pair[1]), UiPalette.VAL)
#endregion


#region P07-1G hints
## Pick the shield the hints talk about (a click on a shield without a drag lands here). Another
## shield folds the old hints; the same one keeps them. Not while dragging.
func select_source(uid: int) -> void:
	if _uid != 0 or core == null or core.is_closed() or not trial._items.has(uid):
		return
	if uid != hint_uid:
		_clear_hints()
		hint_uid = uid
	_refresh()
	_to_top()


## "What's missing": open / close the current gap
func _flip_gap() -> void:
	if _uid == 0 and hint_uid != GridInventory.EMPTY_UID:
		gap_open = not gap_open
	_refresh()
	_to_top()


## "Show a layout": the first one-move layout on the current board, or say none was found this time
func show_example() -> void:
	if _uid == 0 and hint_uid != GridInventory.EMPTY_UID and bool(_gap(trial.board)["solvable"]):
		_examples = P07EarthHints.examples(trial.board, {}, hint_uid, _spare(trial.board))
		example_at = 0 if not _examples.is_empty() else -1
		_none = _examples.is_empty()
		if _none:
			_flash = tx("he_none")
	_refresh()
	_to_top()


## "Another": the next example (wraps)
func next_example() -> void:
	if _uid == 0 and example_at >= 0 and _examples.size() > 1:
		example_at = (example_at + 1) % _examples.size()
	_refresh()
	_to_top()


## "Hide": every hint goes away, the source too
func fold_hints() -> void:
	if _uid == 0:
		_clear_hints()
	_refresh()


## The example on show, else {}
func example() -> Dictionary:
	return _examples[example_at] if example_at >= 0 and example_at < _examples.size() else {}


## The hints sit at the top of the report: show them after a hint key
func _to_top() -> void:
	var scroll := _report.get_parent() as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0


func _clear_hints() -> void:
	hint_uid = GridInventory.EMPTY_UID
	gap_open = false
	_fold_example()


func _fold_example() -> void:
	example_at = -1
	_examples.clear()
	_none = false


## A changed layout (move, undo, reset, other route) folds the example; the rest is recomputed
func _sync_hints() -> void:
	var sig := JSON.stringify(trial.board.to_dict()) if trial != null and trial.board != null else ""
	if sig != _sig:
		_sig = sig
		_fold_example()


func _hint_keys_state() -> void:
	var picked := hint_uid != GridInventory.EMPTY_UID
	var gap_key := hint_keys["gap"] as Button
	gap_key.disabled = not picked
	gap_key.set_pressed_no_signal(gap_open)
	(hint_keys["example"] as Button).disabled = not picked or not bool(_gap(trial.board)["solvable"])
	(hint_keys["next"] as Button).disabled = example_at < 0 or _examples.size() < 2
	(hint_keys["fold"] as Button).disabled = not picked


## Instances of this route that are not on [param target] (the set-aside tray of that layout)
func _spare(target: GridInventory) -> Array:
	var out := []
	for uid in trial._items:
		if not target.has_item(uid):
			out.append(trial.item(uid))
	return out


func _gap(target: GridInventory) -> Dictionary:
	return P07EarthHints.gap(target, {}, hint_uid, _spare(target))


## The hint block of the report: on top once a shield is picked, else one passive line under the lead
func _hint_lines(lines: Array[String], target: GridInventory) -> void:
	_gap_cells = []
	_gap_theirs = []
	if hint_uid == GridInventory.EMPTY_UID:
		lines.append(tx("h_pick"))
		return
	var st := P07EarthHints.status(target, {}, hint_uid)
	var src := hint_uid
	if _goal_on() and src == P07EarthDemo.guard_uid(trial):
		_hint_extra(lines, target)     # P07-1O: the goal already says how A stands
		return
	lines.append(tx("h_head") % _name(src))
	var why := "hs_" + String(st["reason"])
	if bool(st["ready"]):
		var tgt := int(st["target_uid"])
		var on := _rule_on()
		lines.append("   " + tx("hs_ready") % _name(tgt))
		lines.append("   " + tx("hc_orig") % _contrib(st["before"]) + ("" if on else tx("hc_now_mark")))
		lines.append("   " + tx("hc_share") % [_contrib(st["after"]), _short(src), int(st["loss"]), _short(tgt), int(st["gain"])] + (tx("hc_now_mark") if on else ""))
	else:
		lines.append("   " + (tx(why) if TEXT.has(why) else tx("hs_other")))
		var mine: Dictionary = st["before"]
		lines.append("   " + tx("hc_now") % (_contrib(mine) if not mine.is_empty() else tx("hc_none")))
	_hint_extra(lines, target)


## The parts of the hint block the player opened: what's missing, then the example
func _hint_extra(lines: Array[String], target: GridInventory) -> void:
	if gap_open:
		_gap_lines(lines, _gap(target))
	var e := example()
	if not e.is_empty():
		lines.append(tx("he_place" if bool(e["from_tray"]) else "he_show") % [example_at + 1, _examples.size(), _name(int(e["uid"])), _name(int(e["target_uid"]))])
		lines.append("   " + tx("he_note"))
	elif _none:
		lines.append(tx("he_none"))


func _gap_lines(lines: Array[String], g: Dictionary) -> void:
	lines.append(tx("hg_head"))
	var kind := String(g["kind"])
	var named: Array[String] = []
	for u in g["names"]:
		named.append(_name(int(u)))
	var names := ("、" if UiText.lang == "zh" else ", ").join(named)
	var out: Array[String] = []
	match kind:
		P07EarthHints.GAP_READY:
			out.append(tx("hg_ready"))
		P07EarthHints.GAP_OFF_BOARD:
			out.append(tx("hg_off"))
		P07EarthHints.GAP_NO_LAYER, P07EarthHints.GAP_BENCHED, P07EarthHints.GAP_DORMANT:
			out.append(tx("hg_" + kind))
		P07EarthHints.GAP_EDGE:
			out.append(tx("hg_edge") % (g["mine"] as Array).size())
			if int(g["edge"]) > 0:
				out.append(tx("hg_edge_board") % int(g["edge"]))
			if int(g["hole"]) > 0:
				out.append(tx("hg_edge_hole") % int(g["hole"]))
			out.append(tx("hg_edge_fix"))
		P07EarthHints.GAP_CENTRE:
			out.append(tx("hg_centre") % (g["mine"] as Array).size())
			out.append(tx("hg_centre_fix"))
		P07EarthHints.GAP_DIAGONAL:
			out.append(tx("hg_diagonal") % names)
		P07EarthHints.GAP_CANNOT_RECEIVE:
			var why: Dictionary = g["why"]
			for u in g["names"]:
				out.append(tx("hg_cannot") % [_name(int(u)), tx("hw_" + String(why[u]))])
		P07EarthHints.GAP_NO_CONTACT:
			out.append(tx("hg_none") % names)
		P07EarthHints.GAP_SET_ASIDE:
			out.append(tx("hg_aside") % names)
		P07EarthHints.GAP_ALONE:
			pass
		_:
			out.append(tx("hg_unknown"))
	var fixable := kind in [P07EarthHints.GAP_OFF_BOARD, P07EarthHints.GAP_EDGE, P07EarthHints.GAP_CENTRE,
		P07EarthHints.GAP_DIAGONAL, P07EarthHints.GAP_CANNOT_RECEIVE, P07EarthHints.GAP_ALONE]
	if fixable and bool(g["alone"]):
		out.append(tx("hg_alone"))
	for line in out:
		lines.append("   " + line)
	_gap_cells = g["mine"]
	_gap_theirs = g["theirs"]


## "A +1、B +1" for one source's contribution table
func _contrib(table: Dictionary) -> String:
	var parts: Array[String] = []
	for uid in table:
		parts.append("%s %s" % [_short(int(uid)), _plus(int(table[uid]))])
	return ("、" if UiText.lang == "zh" else ", ").join(parts)


## "A" / "B" of the demo shields (the letter after the shared name)
func _short(uid: int) -> String:
	return _name(uid).right(1)


## A press and release that would not change the layout picks the shield for the hints instead:
## released on its own spot and turn, or a set-aside shield released off the board
func _still(pos: Vector2) -> bool:
	var on_board := grid.get_global_rect().has_point(pos)
	var park := _tray.get_global_rect().has_point(pos)
	if not trial.board.has_item(_uid):
		return not on_board
	if park or not on_board:
		return false
	var inst := trial.board.get_item(_uid)
	return grid.cell_at_global(pos) - _offset == inst.origin and _rotation == inst.rotation


func _drop(pos: Vector2) -> void:
	var uid := _uid
	if uid != 0 and core != null and not core.is_closed() and _still(pos):
		_cancel_drag()
		select_source(uid)
		return
	super._drop(pos)


func _draw_hints() -> void:
	if hint_uid != GridInventory.EMPTY_UID and grid.inventory.has_item(hint_uid):
		var r := grid.item_rect(hint_uid).grow(-1.0)
		_mark.draw_rect(r, UiPalette.VAL, false, 2.0)
		_plate(r.position + Vector2(3.0, 3.0), tx("p_source"), UiPalette.VAL)
	if gap_open:
		for c in _gap_cells:
			_cell(c, UiPalette.HP)
		for c in _gap_theirs:
			_cell(c, UiPalette.RECEIVE)
	var e := example()
	if e.is_empty():
		return
	var px := grid.cell_px
	var lo := Vector2(INF, INF)
	for c in e["cells"]:
		var r := Rect2(grid.cell_origin_px(c), Vector2.ONE * px).grow(-2.0)
		_mark.draw_rect(r, Color(UiPalette.ARMOR, 0.22), true)
		_mark.draw_rect(r, UiPalette.ARMOR, false, 2.0)
		lo = Vector2(minf(lo.x, r.position.x), minf(lo.y, r.position.y))
	_plate(lo + Vector2(3.0, 3.0), "%s %s" % [tx("p_example"), _short(int(e["uid"]))], UiPalette.ARMOR)


func _cell(c: Vector2i, color: Color) -> void:
	var r := Rect2(grid.cell_origin_px(c), Vector2.ONE * grid.cell_px).grow(-6.0)
	_mark.draw_rect(r, Color(color, 0.30), true)
	_mark.draw_rect(r, color, false, 2.0)
#endregion
