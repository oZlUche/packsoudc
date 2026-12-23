## P07-L2-07 star-change practice window (the astrologer). Marked "practice only".
## Left: the sample map (full pool, battle-only pool, special points only, a constructed map that cannot build a
## battle), where its random weights come from; the five qual slots and what the next one offers; the nodes you may
## change now; the cards this change uses (Far Reach, Two Readings, Forbear and the type it strikes); a step along a
## road; the next chapter; the rule in three lines.
## Right: the map (gold rings may be changed, teal ones were, the diamond is a marker); chapter, uses left, where you
## stand and the time; what just happened; a revealed result waiting for a choice and its keys; the picked node, what it
## may become and the chances; the cards' account; why every other node may not be changed; the record by time.
## Keys: [Change], [Start over], [Back]. Nothing is saved. Opened by tools/p07/p07_star_reroll.gd and tests only.
class_name P07StarRerollWindow
extends Window

const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
## The constructed sample: the full map without an enemy pool, Far Reach held
const FAIL := "fail"
const SAMPLES: Array[String] = [M.FULL, M.BATTLE_ONLY, M.SPECIAL_ONLY, FAIL]
## How many record lines the right side shows
const LOG_LINES := 8

const TEXT := {
	"title": {"zh": "占星师 · 改星（演练）", "en": "Astrologer · change a star (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 样图与数值只供演练", "en": "Practice only, does not affect a real run · sample maps and numbers for the practice only"},
	"k_change": {"zh": "确认改星", "en": "Change"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_sample": {"zh": "样图", "en": "Sample map"},
	"s_full": {"zh": "全池", "en": "Full pool"},
	"s_battle_only": {"zh": "仅战斗", "en": "Battles only"},
	"s_special_only": {"zh": "全特殊", "en": "Special points only"},
	"s_fail": {"zh": "改不成（构造）", "en": "Cannot be built (constructed)"},
	"src": {"zh": "随机权重来自 %s：%s", "en": "Random weights from %s: %s"},
	"src_fail": {"zh": "构造：这张图没有敌人可放，改成战斗的会改不成；带着远引", "en": "Constructed: no foes can be placed on this map, so a change into a battle cannot be made; Far Reach held"},
	"g_slots": {"zh": "五个质变位（明确无信）", "en": "The five qual slots (explicitly faithless)"},
	"slot": {"zh": "%d 级：%s", "en": "Level %d: %s"},
	"slot_free": {"zh": "空", "en": "free"},
	"slots_full": {"zh": "五位都已选", "en": "All five slots are taken"},
	"offer": {"zh": "%d 级可拿：", "en": "Level %d offers:"},
	"generic": {"zh": "通用", "en": "Generic"},
	"g_target": {"zh": "可改的点", "en": "Nodes you may change"},
	"t_row": {"zh": "%d 号%s · %d 边", "en": "%d %s · edges %d"},
	"skill_off": {"zh": "现在不能改星：%s", "en": "No star change now: %s"},
	"g_use": {"zh": "这一次用的牌", "en": "Cards for this change"},
	"use_none": {"zh": "没有持有可在这时用的牌", "en": "No card held that works here"},
	"avoid_pick": {"zh": "剔除哪一类：", "en": "Strike which type:"},
	"g_step": {"zh": "走一步", "en": "Take a step"},
	"step_to": {"zh": "→ %d 号", "en": "→ %d"},
	"g_chapter": {"zh": "过章", "en": "Chapter"},
	"k_chapter": {"zh": "下一章", "en": "Next chapter"},
	"r_1": {"zh": "点技能后只亮能改的点；看一处不扣，确认才扣 1 次并立刻揭晓。每章 2 次，最短可走的路 2 条边内（远引到 3）。", "en": "Only nodes that may be changed light up; looking costs nothing, a confirm spends one use and reveals at once. Two a chapter, within two edges along the shortest road you can walk (three with Far Reach)."},
	"r_2": {"zh": "只换这一处的内容：路、距离、时间、危险与奖励档不变。先去掉原类和这里不许的，再按本图的权重抽；新内容照新类型重新来，旧的不带过去。", "en": "Only what is at the node changes: roads, distances, time, danger and reward tier stay. The old type and what may not stand here are struck first, then the map's own weights draw; the new content is made afresh, nothing of the old carries over."},
	"r_3": {"zh": "特殊点、唯一补给、有进度或物资的点、去过的点都不能改；本章改过的点不再改；读档不重抽。", "en": "Special points, the only supply, nodes with progress or stores, and visited nodes cannot be changed; a node changed this chapter stays; loading does not draw again."},
	"status": {"zh": "第 %d 章 · 剩 %d 次 · 站在 %d 号 · 时间 %d", "en": "Chapter %d · uses left %d · at %d · time %d"},
	"g_pending": {"zh": "揭晓的结果", "en": "The revealed result"},
	"p_two": {"zh": "%d 号可变成 %s 或 %s，选一个（不能退回）", "en": "%d may become %s or %s: pick one (no way back)"},
	"p_one": {"zh": "%d 号揭晓为 %s：采用，或保留原来的%s（仍算用过一次）", "en": "%d is revealed as %s: take it, or keep the old %s (the use still counts)"},
	"k_take_new": {"zh": "采用%s", "en": "Take %s"},
	"k_keep_old": {"zh": "保留%s", "en": "Keep %s"},
	"g_look": {"zh": "看这一处", "en": "This node"},
	"look": {"zh": "%d 号 · %s · %d 条边", "en": "%d · %s · edges %d"},
	"look_why": {"zh": "%d 号 · %s：%s", "en": "%d · %s: %s"},
	"chance": {"zh": "%s %d/%d（%d%%）", "en": "%s %d/%d (%d%%)"},
	"no_chance": {"zh": "没有可变成的类型", "en": "Nothing it may become"},
	"base_was": {"zh": "剔除前：%s", "en": "Before striking: %s"},
	"g_ledger": {"zh": "牌的账目", "en": "The cards' account"},
	"l_p1": {"zh": "%s：到过 %d 个改过的点，%d 层，每战首次自主命中 +%d", "en": "%s: changed nodes reached %d, layers %d, each fight's first own hit +%d"},
	"l_p2": {"zh": "%s：路标指向 %s，已省时间 %d", "en": "%s: markers toward %s, time saved %d"},
	"l_p2_none": {"zh": "%s：没有路标，已省时间 %d", "en": "%s: no marker, time saved %d"},
	"l_p2_at": {"zh": "%d 号", "en": "%d"},
	"l_p3": {"zh": "%s：%s", "en": "%s: %s"},
	"l_p3_row": {"zh": "第 %d 章 %d 号%s盾 %d", "en": "ch. %d at %d%s shield %d"},
	"l_p3_first": {"zh": "（首战）", "en": " (first)"},
	"l_p3_none": {"zh": "还没打过", "en": "no fight yet"},
	"l_p4": {"zh": "%s：本章经验 %d / %d", "en": "%s: exp this chapter %d / %d"},
	"l_not_held": {"zh": "%s：未持有", "en": "%s: not held"},
	"g_why": {"zh": "不能改的点", "en": "Nodes that cannot be changed"},
	"g_log": {"zh": "记录", "en": "Record"},
	"m_applied": {"zh": "%d 号从%s改成%s。本章还剩 %d 次。", "en": "%d changed from %s to %s. Uses left this chapter: %d."},
	"m_kept": {"zh": "%d 号保留%s；这一次算用过，本章不再改它。", "en": "%d keeps %s; the use counts and it stays as it is this chapter."},
	"m_fail": {"zh": "%d 号这次没有变。", "en": "%d did not change this time."},
	"m_refuse": {"zh": "不能改：%s", "en": "Cannot change: %s"},
	"m_step": {"zh": "走到 %d 号，花 %d 时间。", "en": "Walked to %d, %d time spent."},
	"m_marker": {"zh": "朝路标走近，少花 1 时间。", "en": "Closer to a marker: 1 time less."},
	"m_arrive": {"zh": "到了改过的点。", "en": "A changed node reached."},
	"m_fight": {"zh": "这里要打一场。", "en": "A fight here."},
	"m_fight_with": {"zh": "这里要打一场：%s。", "en": "A fight here: %s."},
	"f_shield": {"zh": "开场盾 %d", "en": "shield %d at the start"},
	"f_hit": {"zh": "首次自主命中 +%d", "en": "first own hit +%d"},
	"f_join": {"zh": "，", "en": ", "},
	"sep": {"zh": "", "en": " "},
	"m_no_road": {"zh": "那边没有能走的路。", "en": "No road leads there."},
	"m_chapter": {"zh": "第 %d 章：另一张图，两次改星。", "en": "Chapter %d: another map, two uses."},
	"m_take": {"zh": "%d 级拿了%s。", "en": "Level %d took %s."},
	"m_take_no": {"zh": "不能拿：%s", "en": "Cannot take: %s"},
	"log_reveal": {"zh": "%d 号揭晓：%s", "en": "%d revealed: %s"},
	"log_apply": {"zh": "%d 号：%s → %s", "en": "%d: %s → %s"},
	"log_keep": {"zh": "%d 号保留%s", "en": "%d kept %s"},
	"log_fail": {"zh": "%d 号没有变", "en": "%d unchanged"},
	"log_refuse": {"zh": "%d 号不能改：%s", "en": "%d refused: %s"},
	"log_step": {"zh": "%d → %d，时间 %d", "en": "%d → %d, time %d"},
	"log_marker": {"zh": "得路标：%d 号", "en": "Marker: %d"},
	"log_marker_used": {"zh": "用掉 %d 号的路标", "en": "Marker of %d used"},
	"log_marker_full": {"zh": "路标已满，没再给", "en": "Markers full, none given"},
	"log_arrive": {"zh": "到达改过的 %d 号", "en": "Changed node %d reached"},
	"log_exp": {"zh": "观星 +%d 经验", "en": "Stargazing +%d exp"},
	"log_fight": {"zh": "%d 号开打", "en": "Fight at %d"},
	"log_fight_with": {"zh": "%d 号开打：%s", "en": "Fight at %d: %s"},
	"log_chapter": {"zh": "第 %d 章", "en": "Chapter %d"},
	"log_take": {"zh": "%d 级：%s", "en": "Level %d: %s"},
	"log_open": {"zh": "开始：%s", "en": "Start: %s"},
	"log_reveal_mark": {"zh": "%d 号揭开：%s", "en": "%d turns out: %s"},
}

## Card names and one-line rules
const CARD_TEXT := {
	"04P1": [{"zh": "择路", "en": "Pathfinding"}, {"zh": "每到一个自己改成新类型的点，此后每战首次自主武器命中 +4，至多 4 个点", "en": "Each node you changed into a new type and reach: +4 to each fight's first own weapon hit, up to 4 nodes"}],
	"04P2": [{"zh": "移星", "en": "Star Shift"}, {"zh": "从恰好 2 或 3 条边外改成，得 1 枚路标（至多 2 枚）；朝它走近的第一步少花 1 时间", "en": "A change from exactly 2 or 3 edges gives a marker (up to 2); the first step closer to it costs 1 time less"}],
	"04P3": [{"zh": "守成", "en": "Hold Fast"}, {"zh": "每章首战每个未用次数给 8 盾，之后每战按当时未用次数各给 4", "en": "The chapter's first fight: 8 shield a use left; later fights: 4 a use left then"}],
	"04P4": [{"zh": "观星", "en": "Stargazing"}, {"zh": "每个不同改星点首次到达得 4 经验，每章至多 8", "en": "First arrival at each changed node: 4 exp, up to 8 a chapter"}],
	"04S1": [{"zh": "双解", "en": "Two Readings"}, {"zh": "抽取前用：按权重给两种不同类型，必须选一个", "en": "Before the draw: two different types by weight, pick one"}],
	"04S2": [{"zh": "远引", "en": "Far Reach"}, {"zh": "选点时用：也能选恰好 3 条边外的点", "en": "When picking: a node exactly three edges away may be picked too"}],
	"04S3": [{"zh": "悔棋", "en": "Take Back"}, {"zh": "单个结果揭晓后用：保留原类型，仍算用过一次", "en": "After a single result: keep the old type, the use still counts"}],
	"04S4": [{"zh": "避忌", "en": "Forbear"}, {"zh": "抽取前用：先剔除一类再抽", "en": "Before the draw: strike one type first"}],
}

const WHY_TEXT := {
	"battle": {"zh": "正在打或等着开打", "en": "a fight is on or waiting"},
	"moving": {"zh": "还在路上", "en": "still on the way"},
	"event": {"zh": "有事件等着回答", "en": "an event waits for an answer"},
	"picking": {"zh": "选牌界面开着", "en": "a card pick is open"},
	"pending": {"zh": "先把揭晓的结果定下来", "en": "settle the revealed result first"},
	"no_uses": {"zh": "本章两次都用过了", "en": "both uses of this chapter are spent"},
	"no_target": {"zh": "这张图上现在没有能改的点", "en": "nothing on this map may be changed now"},
	"structural": {"zh": "出生、核心、撤离或岔路", "en": "a start, core, exit or fork"},
	"special": {"zh": "特殊点", "en": "a special point"},
	"guard": {"zh": "这一路唯一的补给", "en": "the only supply on the way"},
	"anchor": {"zh": "委托要用的点", "en": "a commission needs it"},
	"hunter": {"zh": "猎手在那里", "en": "a hunter stands there"},
	"stash": {"zh": "那里存着物资", "en": "supplies are stored there"},
	"unknown": {"zh": "还看不出是什么", "en": "not known yet"},
	"changed": {"zh": "本章改过", "en": "changed this chapter"},
	"here": {"zh": "你就站在这里", "en": "you stand here"},
	"visited": {"zh": "去过了", "en": "visited"},
	"unresolved": {"zh": "那里的事件还没结", "en": "its event is not settled"},
	"progress": {"zh": "已经动过（搜过、开过或用过）", "en": "already touched (searched, opened or used)"},
	"unreachable": {"zh": "走不到", "en": "no road leads there"},
	"far": {"zh": "超过 3 条边", "en": "more than three edges away"},
	"needs_far": {"zh": "恰好 3 条边，要用远引", "en": "exactly three edges: needs Far Reach"},
	"no_candidate": {"zh": "除了原来的类型没有别的可变", "en": "nothing else it may become"},
	"not_held": {"zh": "没有这张牌", "en": "that card is not held"},
	"two_short": {"zh": "可变的不到两种", "en": "fewer than two types to show"},
	"avoid_bad": {"zh": "这一类本来就抽不到", "en": "that type could not be drawn anyway"},
	"avoid_empty": {"zh": "剔除后剩下的不够", "en": "too little is left after striking it"},
	"build_failed": {"zh": "这次没能改成", "en": "it could not be made this time"},
	"no_pending": {"zh": "没有等着定的结果", "en": "nothing waits"},
	"bad_choice": {"zh": "没有这一项", "en": "no such choice"},
	"two_only": {"zh": "两种结果时不能保留原类型", "en": "with two results the old type cannot be kept"},
	"no_road": {"zh": "那边没有能走的路", "en": "no road leads there"},
	"not_faithless": {"zh": "奉神时质变位不给角色牌", "en": "with a god the slots give no character cards"},
	"no_slot": {"zh": "五个质变位都用了", "en": "all five slots are taken"},
	"taken": {"zh": "已经拿过", "en": "taken already"},
}

var practice: P07StarRerollPractice = null
var sample := M.FULL
var target := -1
var use_far := false
var use_two := false
var avoid := ""
var message := ""
## Keys, for the tool and the tests
var sample_keys := {}
var card_keys := {}
var target_keys := {}
var use_keys := {}
var avoid_keys := {}
var step_keys := {}
var choice_keys := {}
var chapter_key: Button = null
var change_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var map_view: P07StarRerollMap = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _anchor: Control = null
var _keep_left := 0


static func tx(key: String) -> String:
	if TEXT.has(key):
		return UiText.pick(TEXT[key], key)
	if WHY_TEXT.has(key):
		return UiText.pick(WHY_TEXT[key], key)
	return key


static func card_name(id: String) -> String:
	if id == K.GENERIC:
		return tx("generic")
	return "【%s】" % UiText.pick(CARD_TEXT[id][0], id) if CARD_TEXT.has(id) else id


static func card_rule(id: String) -> String:
	return UiText.pick(CARD_TEXT[id][1], "") if CARD_TEXT.has(id) else ""


static func type_name(t: Variant) -> String:
	var s := StringName(String(t))
	return "?" if s == &"random" else NodeText.label_of(s)


static func why_text(why: String) -> String:
	return tx(why) if WHY_TEXT.has(why) else why


## Open on [param host] with sample [param at]
static func open(host: Node, at: String = M.FULL) -> P07StarRerollWindow:
	if host == null:
		return null
	var w := P07StarRerollWindow.new()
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
	_right = _column(bg, "Map", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	change_key = UiTheme.make_stone_button(tx("k_change"), change)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [change_key, restart_key, back_key]:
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
## A sample map, with [param cards] taken at the slots in order (the generic fallback allowed)
func pick_sample(s: String, cards: Array = []) -> void:
	if _closed:
		return
	sample = s if SAMPLES.has(s) else M.FULL
	var list: Array = cards.duplicate()
	if sample == FAIL and not list.has(K.S2):
		list.push_front(K.S2)
	practice = P.open(M.FULL if sample == FAIL else sample, list, {"no_enemies": sample == FAIL})
	target = -1
	_reset_use()
	message = ""
	_refresh()
	_keep_left = 0
	_anchor = sample_keys.get(sample, null)


## The cards taken so far, generic picks included (to carry them to another sample)
func taken() -> Array:
	var out: Array = []
	for pk in practice.picks:
		out.append(String(pk["card"]))
	return out


## Take a card (or the generic fallback) at the next slot
func take_card(c: String) -> String:
	if _closed:
		return ""
	var at := K.next_slot(practice.picks)
	var why := practice.take(c)
	message = tx("m_take") % [at, card_name(c)] if why == "" else tx("m_take_no") % why_text(why)
	_refresh()
	_anchor = card_keys.get(c, null)
	return why


func pick_target(id: int) -> void:
	if _closed:
		return
	target = id
	if avoid != "" and not _base_types().has(avoid):
		avoid = ""
	_refresh()
	_anchor = target_keys.get(id, null)


func toggle_far() -> void:
	if _closed or not practice.holds(K.S2):
		return
	use_far = not use_far
	if not use_far and int(practice.row_of(target, true).get("dist", -1)) == R.FAR_REACH:
		target = -1
	_refresh()
	_anchor = use_keys.get("far", null)


func toggle_two() -> void:
	if _closed or not practice.holds(K.S1):
		return
	use_two = not use_two
	_refresh()
	_anchor = use_keys.get("two", null)


## Strike [param t] before the draw ("" = strike nothing)
func set_avoid(t: String) -> void:
	if _closed or (t != "" and not practice.holds(K.S4)):
		return
	avoid = "" if t == avoid else t
	_refresh()
	_anchor = avoid_keys.get(t, use_keys.get("avoid", null))


func opts() -> Dictionary:
	return {"far": use_far, "two": use_two, "avoid": avoid}


## [Change]: spend one use on the picked node and reveal
func change() -> Dictionary:
	if _closed or target < 0:
		return {}
	var id := target
	var from := String(NodeEvents.effective_type(practice.graph().get_node(id)))
	var r := practice.confirm(id, opts())
	var why := String(r["why"])
	if why == P.X_BUILD:
		message = tx("m_fail") % id
	elif why != "":
		message = tx("m_refuse") % why_text(why)
	elif bool(r["applied"]):
		message = tx("m_applied") % [id, type_name(from), type_name((r["types"] as Array)[0]), practice.left()]
	else:
		message = ""
	if why == "":
		_reset_use()
	_refresh()
	return r


## Two results: take the [param i]-th
func choose(i: int) -> Dictionary:
	if _closed:
		return {}
	var w := practice.pending()
	var r := practice.choose(i)
	if String(r["why"]) == "":
		message = tx("m_applied") % [int(w["node"]), type_name(w["from"]), type_name(r["type"]), practice.left()]
	_refresh()
	return r


func adopt() -> Dictionary:
	if _closed:
		return {}
	var w := practice.pending()
	var r := practice.adopt()
	if String(r["why"]) == "":
		message = tx("m_applied") % [int(w["node"]), type_name(w["from"]), type_name(r["type"]), practice.left()]
	_refresh()
	return r


func keep() -> Dictionary:
	if _closed:
		return {}
	var w := practice.pending()
	var r := practice.keep()
	if String(r["why"]) == "":
		message = tx("m_kept") % [int(w["node"]), type_name(w["from"])]
	_refresh()
	return r


func step(id: int) -> Dictionary:
	if _closed:
		return {}
	var n0 := (practice.record["battles"] as Array).size()
	var a0 := (practice.record["arrived"] as Dictionary).size()
	var r := practice.step_to(id)
	if String(r["why"]) != "":
		message = tx("m_no_road")
	else:
		message = tx("m_step") % [id, int(r["time"])]
		if int(r["marker"]) >= 0:
			message += tx("sep") + tx("m_marker")
		if (practice.record["arrived"] as Dictionary).size() > a0:
			message += tx("sep") + tx("m_arrive")
		if (practice.record["battles"] as Array).size() > n0:
			var b: Dictionary = (practice.record["battles"] as Array).back()
			message += tx("sep") + fight_text(int(b["shield"]), int(b["bonus"]))
		if target == id or (target >= 0 and String(practice.row_of(target, use_far).get("why", "")) != ""):
			target = -1
	_refresh()
	return r


func next_chapter() -> Dictionary:
	if _closed:
		return {}
	var r := practice.next_chapter()
	if String(r["why"]) == "":
		message = tx("m_chapter") % practice.chapter()
		target = -1
		_reset_use()
	else:
		message = tx("m_refuse") % why_text(String(r["why"]))
	_refresh()
	return r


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


func _reset_use() -> void:
	use_far = false
	use_two = false
	avoid = ""
#endregion


#region texts
## The chances as one line: "搜索点 2/7（29%）· ..."
static func chances_line(rows: Array) -> String:
	var parts: Array = []
	for c in rows:
		var w := int(c[1])
		var total := int(c[2])
		parts.append(tx("chance") % [type_name(c[0]), w, total, roundi(100.0 * w / maxf(1.0, total))])
	return " · ".join(parts) if not parts.is_empty() else tx("no_chance")


func source_line() -> String:
	if sample == FAIL:
		return tx("src_fail")
	var parts: Array = []
	for c in R.chances(practice.weights()):
		parts.append("%s %d" % [type_name(c[0]), int(c[1])])
	return tx("src") % [M.SOURCE_FILE % String(M.SOURCE[sample]), " · ".join(parts)]


func slots_line() -> String:
	var parts: Array = []
	for i in K.SLOTS.size():
		var lv := K.SLOTS[i]
		parts.append(tx("slot") % [lv, card_name(String(practice.picks[i]["card"])) if i < practice.picks.size() else tx("slot_free")])
	return " · ".join(parts)


func status_line() -> String:
	return tx("status") % [practice.chapter(), practice.left(), practice.here(), practice.travel().clock.total]


func pending_line() -> String:
	var w := practice.pending()
	if w.is_empty():
		return ""
	if bool(w.get("two", false)):
		return tx("p_two") % [int(w["node"]), type_name(w["types"][0]), type_name(w["types"][1])]
	return tx("p_one") % [int(w["node"]), type_name(w["types"][0]), type_name(w["from"])]


func look_lines() -> Array:
	if target < 0:
		return []
	var pv := practice.preview(target, opts())
	var why := String(pv["why"])
	var out: Array = []
	if why != "" and why != R.W_PENDING:
		out.append(tx("look_why") % [target, type_name(pv["from"]), why_text(why)])
		return out
	out.append(tx("look") % [target, type_name(pv["from"]), int(pv["dist"])])
	out.append(chances_line(pv["chances"]))
	if avoid != "":
		out.append(tx("base_was") % chances_line(pv["base"]))
	return out


func ledger_lines() -> Array:
	var out: Array = []
	var p := practice
	out.append(tx("l_p1") % [card_name(K.P1), (p.record["arrived"] as Dictionary).size(), p.p1_points(), p.hit_bonus()] if p.holds(K.P1) else tx("l_not_held") % card_name(K.P1))
	if p.holds(K.P2):
		var ms: Array = []
		for m in p.markers():
			ms.append(tx("l_p2_at") % int(m["target"]))
		if ms.is_empty():
			out.append(tx("l_p2_none") % [card_name(K.P2), int(p.record["p2"]["saved"])])
		else:
			out.append(tx("l_p2") % [card_name(K.P2), tx("f_join").join(PackedStringArray(ms)), int(p.record["p2"]["saved"])])
	else:
		out.append(tx("l_not_held") % card_name(K.P2))
	if p.holds(K.P3):
		var rows: Array = []
		for b in p.record["battles"]:
			rows.append(tx("l_p3_row") % [int(b["chapter"]), int(b["id"]), tx("l_p3_first") if bool(b["first"]) else "", int(b["shield"])])
		out.append(tx("l_p3") % [card_name(K.P3), "; ".join(rows) if not rows.is_empty() else tx("l_p3_none")])
	else:
		out.append(tx("l_not_held") % card_name(K.P3))
	out.append(tx("l_p4") % [card_name(K.P4), p.exp_of(p.chapter()), int(K.NUMBERS["p4_max"])] if p.holds(K.P4) else tx("l_not_held") % card_name(K.P4))
	return out


func why_lines() -> Array:
	var out: Array = []
	for row in practice.rows(use_far):
		var why := String(row["why"])
		if why == "" or why == R.N_STRUCTURAL:
			continue
		out.append(tx("look_why") % [int(row["id"]), type_name(row["type"]), why_text(why)])
	return out


## One record line, as the player reads it ("" = not shown)
## What a fight brings, only the parts that are there ("" = nothing)
static func fight_parts(shield: int, bonus: int) -> String:
	var parts: Array = []
	if shield > 0:
		parts.append(tx("f_shield") % shield)
	if bonus > 0:
		parts.append(tx("f_hit") % bonus)
	return tx("f_join").join(PackedStringArray(parts))


static func fight_text(shield: int, bonus: int) -> String:
	var parts := fight_parts(shield, bonus)
	return tx("m_fight") if parts == "" else tx("m_fight_with") % parts


static func log_text(line: Dictionary) -> String:
	match String(line.get("act", "")):
		"open":
			return tx("log_open") % String(line.get("source", ""))
		"take":
			return tx("log_take") % [int(line["slot"]), card_name(String(line["card"]))]
		"reveal":
			var names: Array = []
			for x in line["types"]:
				names.append(type_name(x))
			return tx("log_reveal") % [int(line["id"]), " / ".join(names)]
		"apply":
			return tx("log_apply") % [int(line["id"]), type_name(line["from"]), type_name(line["to"])]
		"keep":
			return tx("log_keep") % [int(line["id"]), type_name(line["from"])]
		"fail":
			return tx("log_fail") % int(line["id"])
		"refuse":
			return tx("log_refuse") % [int(line["id"]), why_text(String(line["why"]))]
		"step":
			return tx("log_step") % [int(line["from"]), int(line["to"]), int(line["time"])]
		"marker":
			return tx("log_marker") % int(line["id"])
		"marker_used":
			return tx("log_marker_used") % int(line["target"])
		"marker_full":
			return tx("log_marker_full")
		"arrive_changed":
			return tx("log_arrive") % int(line["id"])
		"exp":
			return tx("log_exp") % int(line["add"])
		"fight":
			var parts := fight_parts(int(line["shield"]), int(line["bonus"]))
			if parts == "":
				return tx("log_fight") % int(line["id"])
			return tx("log_fight_with") % [int(line["id"]), parts]
		"chapter":
			return tx("log_chapter") % int(line["chapter"])
		"reveal_mark":
			return tx("log_reveal_mark") % [int(line["id"]), type_name(line["type"])]
	return ""


func log_lines() -> Array:
	var out: Array = []
	for line in practice.record["log"]:
		var s := log_text(line)
		if s != "":
			out.append(s)
	return out.slice(maxi(0, out.size() - LOG_LINES))


## Everything the left / right side shows, labels and chips, one per line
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


func _base_types() -> Array:
	var out: Array = []
	if target < 0:
		return out
	for c in practice.preview(target, {"far": use_far})["base"]:
		out.append(String(c[0]))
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
	(b as StoneChip).set_state_ink("on", INK)     # a chosen chip reads in light ink on its dark stone
	(b as StoneChip).focus_ring(GOLD)     # QA-Star-Reroll keyboard focus: the chip takes focus and shows a gold ring (chosen = dark stone, hover = its own stone)
	flow.add_child(b)
	return b


## The chips the list shows now, by group letter and key
func chips() -> Dictionary:
	var out := {}
	for pair in [["s", sample_keys], ["c", card_keys], ["t", target_keys], ["u", use_keys], ["a", avoid_keys], ["w", step_keys], ["p", choice_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				out[String(pair[0]) + str(k)] = b
	return out


func _refresh_list() -> void:
	_clear(_list)
	for d in [sample_keys, card_keys, target_keys, use_keys, avoid_keys, step_keys]:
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
		_line_in(_list, tx("offer") % next, 14, DIM)
		var offer := _flow(_list, "Offer")
		for c in K.offer(practice.picks, practice.faithless):
			var cid := c
			card_keys[c] = _chip(offer, card_name(c), false, func(): take_card(cid))
	for c in practice.held():
		_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)
	_line_in(_list, tx("g_target"), 17, GOLD)
	var w := practice.skill_why()
	if w != R.W_OK and w != R.W_PENDING:
		_line_in(_list, tx("skill_off") % why_text(w), 14, INK)
	var targets := _flow(_list, "Targets")
	for row in practice.rows(use_far):
		if String(row["why"]) != "" or w == R.W_NO_USES:
			continue
		var id := int(row["id"])
		target_keys[id] = _chip(targets, tx("t_row") % [id, type_name(row["type"]), int(row["dist"])], id == target, func(): pick_target(id))
	_line_in(_list, tx("g_use"), 17, GOLD)
	var uses := _flow(_list, "Uses")
	if practice.holds(K.S2):
		use_keys["far"] = _chip(uses, card_name(K.S2), use_far, toggle_far)
	if practice.holds(K.S1):
		use_keys["two"] = _chip(uses, card_name(K.S1), use_two, toggle_two)
	if practice.holds(K.S4):
		use_keys["avoid"] = _chip(uses, card_name(K.S4), avoid != "", func(): set_avoid(""))
	if use_keys.is_empty():
		_line_in(_list, tx("use_none"), 14, DIM)
	if practice.holds(K.S4) and target >= 0 and not _base_types().is_empty():
		_line_in(_list, tx("avoid_pick"), 14, DIM)
		var types := _flow(_list, "Avoid")
		for t in _base_types():
			var at := String(t)
			avoid_keys[at] = _chip(types, type_name(at), avoid == at, func(): set_avoid(at))
	_line_in(_list, tx("g_step"), 17, GOLD)
	var steps := _flow(_list, "Steps")
	for n in practice.travel().available_moves():
		var to := n
		step_keys[n] = _chip(steps, tx("step_to") % n, false, func(): step(to))
	_line_in(_list, tx("g_chapter"), 17, GOLD)
	var ch := _flow(_list, "Chapter")
	chapter_key = _chip(ch, tx("k_chapter"), false, next_chapter)
	for k in ["r_1", "r_2", "r_3"]:
		_line_in(_list, tx(k), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	choice_keys.clear()
	map_view = P07StarRerollMap.new()
	_right.add_child(map_view)
	map_view.show_practice(practice, target, use_far)
	_line_in(_right, status_line(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	var pend := pending_line()
	if pend != "":
		_line_in(_right, tx("g_pending"), 17, GOLD)
		_line_in(_right, pend, 15, INK)
		var keys := _flow(_right, "Choice")
		var w := practice.pending()
		if bool(w.get("two", false)):
			for i in 2:
				var at := i
				choice_keys[i] = _chip(keys, tx("k_take_new") % type_name(w["types"][i]), false, func(): choose(at))
		else:
			choice_keys["adopt"] = _chip(keys, tx("k_take_new") % type_name(w["types"][0]), false, adopt)
			choice_keys["keep"] = _chip(keys, tx("k_keep_old") % type_name(w["from"]), false, keep)
	var look := look_lines()
	if not look.is_empty():
		_line_in(_right, tx("g_look"), 17, GOLD)
		for s in look:
			_line_in(_right, s, 15, INK)
	_line_in(_right, tx("g_ledger"), 17, GOLD)
	for s in ledger_lines():
		_line_in(_right, s, 14, INK)
	var why := why_lines()
	if not why.is_empty():
		_line_in(_right, tx("g_why"), 17, GOLD)
		for s in why:
			_line_in(_right, s, 14, DIM)
	_line_in(_right, tx("g_log"), 17, GOLD)
	for s in log_lines():
		_line_in(_right, s, 14, DIM)
	change_key.disabled = target < 0 or practice.skill_why() != R.W_OK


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
		(keys[focused] as Control).grab_focus()     # the list is built again: the focus stays on the same chip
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
