## P07-L1-16 A1 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开）：走到最近的普通战斗点 → 战前屏左下
## 「退回」的位置是「逃跑 100%」，上面一行「随机应变 3/3」→ 按下：回地图、人留在原点，「已脱身 · 敌人仍在」+「再次挑战」→
## 再按一次旧页的键不重来 → 「再次挑战」回战前屏（新一次接敌）→ 开战。之后偷袭花掉一次 → 升级的普通选牌框下有「角色牌 ▶」，
## 展开是「留一手」（2/3 → 3/4）和六张闪避牌（A2：只给预览），拿「留一手」：这一次算选过、不发普通牌。另：开关关着仍是「退回」、没有角色牌。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const PREFIX := "p07_l116_flow"


static func _nearest(run: RunState, kind: StringName = &"battle") -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == kind and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]):
				best = id
	return best


static func _start(root: Window, on: bool) -> Node:
	var g := Formal.game(root, PREFIX + ("" if on else "_off"))
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = on
	var run := Formal.depart(g, int(R.ROUTE["seed"]))
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])):
		R._free(g)
		return null
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只把生命上限调到 10000，别的不碰
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	return g


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-16 · 正式流程：战前屏「逃跑 100%」→ 留在原点「已脱身 · 敌人仍在」→ 旧页不重来 → 再次挑战 → 开战")
	var was := UiText.lang
	var g := _start(root, true)
	t.not_null(g, "出发")
	if g == null:
		return
	UiText.lang = "zh"
	var flow: GameFlow = g.flow
	var run := flow.run
	var target := _nearest(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到最近的战斗点 %d" % target)
	var pre = g.overlay()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "战前屏")
	var key: IconButton = pre.escape_button() if pre != null else null
	t.not_null(key, "左下是「逃跑」")
	t.is_null(pre.retreat_button() if pre != null else null, "没有「退回」")
	if key == null:
		R._free(g)
		UiText.lang = was
		return
	t.eq([key.art_label, key.disabled, key.tooltip_text], ["逃跑 100%", false, "必定脱身，不耗随机应变。成功后可继续移动，敌人仍在"], "免费必逃，悬停一句说明")
	t.eq((pre.chances_label() as Label).text, "随机应变 3/3", "上面一行：随机应变 3/3")
	var steps := run.travel.clock.total
	var res: Dictionary = pre.escape_try()
	t.eq([bool(res["ok"]), String(res["outcome"])], [true, L.O_STAY], "逃掉了")
	t.eq(flow.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq([run.travel.current_id, run.travel.clock.total], [target, steps], "人在原点、不走一步")
	var map = g.base()
	var stay: P07EncounterActionsStay = map.stay_box() if map != null else null
	t.not_null(stay, "地图上一块「已脱身」")
	if stay != null:
		t.eq((stay.find_child("StayLine", true, false) as Label).text, "已脱身 · 敌人仍在", "写着「已脱身 · 敌人仍在」")
		t.eq(stay.again_key().text, "再次挑战", "「再次挑战」键")
	t.eq(pre.escape_try(), {}, "旧页的键已灰：再按什么都不做")
	t.eq(String(flow.escape_battle(pre.escape_view())["outcome"]), L.O_STAY, "旧页的确认再交一次：只回第一次的结果")
	t.eq(flow.screen, GameFlow.Screen.MAP, "仍在地图")
	if stay != null:
		t.eq(stay.again(), "", "按「再次挑战」")
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "回到战前屏")
	var pre2 = g.overlay()
	t.eq(int(pre2.escape_view()["enc"]), int(pre.escape_view()["enc"]) + 1, "新一次接敌")
	t.check(pre2.start_battle(), "开战")
	Support.settle(flow)
	t.check(run.map.get_node(target).is_visited(), "这一场打了")
	t.is_null(g.base().stay_box(), "「已脱身」收掉")
	R._free(g)
	UiText.lang = was


static func frame_keep(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-16 · 选牌框：实付后新开的普通选牌有「角色牌 ▶」，展开是「留一手」2/3 → 3/4，拿它不发普通牌（中英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		var g := _start(root, true)
		if g == null:
			t.check(false, "出发")
			continue
		UiText.lang = lang     # 游戏场景开起来时按设置重置语言：之后再设
		var flow: GameFlow = g.flow
		var run := flow.run
		t.eq(run.use_skill(P07EncounterActions.AMBUSH), "", "%s：偷袭花掉一次" % lang)
		var lv := LevelModule.of(run)
		lv.gain(float(lv.rules().total_for(lv.level() + 1)) - lv.xp + 0.001, &"test")
		var map = g.base()
		t.check(map.show_level_pick(), "%s：弹选牌" % lang)
		var panel: LevelPickPanel = map.level_pick_panel()
		var box: P07EncounterActionsCards = panel.role_box if panel != null else null
		t.check(box != null and box.visible, "%s：普通牌下面有角色牌" % lang)
		if box == null:
			R._free(g)
			continue
		t.eq(box.key().text, ("角色牌 ▶ · 7" if lang == "zh" else "Hero cards ▶ · 7"), "%s：收着，写着几张" % lang)
		t.eq(box.cards().size(), 0, "%s：收着不摆牌" % lang)
		box.key().pressed.emit()
		var cards := box.cards()
		var names: Array[String] = []
		for c in cards:
			names.append(String(c.name))
		t.eq(names, ["Role_keep", "Role_light_step", "Role_scurry", "Role_momentum", "Role_see_through", "Role_seize", "Role_case_mark"],
			"%s：展开七张：「留一手」+ 六张闪避牌" % lang)
		if cards.size() != 7:
			R._free(g)
			continue
		var light := cards[1] as Button
		t.eq([light.disabled, light.find_child("Preview", true, false) != null, (cards[0] as Button).disabled], [true, true, false],
			"%s：六张只给预览（灰、写着暂不能选），「留一手」可选" % lang)
		t.eq((light.find_child("Body", true, false) as Label).text, ("开场闪避 1 → 2 层" if lang == "zh" else "Opening Dodge 1 → 2 layers"),
			"%s：轻步从自带的 1 层起算" % lang)
		var before_preview := lv.picks_done
		panel.choose_role("light_step")
		t.eq(lv.picks_done, before_preview, "%s：按预览牌不占这次选牌" % lang)
		var card := cards[0]
		var body := (card.find_child("Body", true, false) as Label).text
		t.eq(body, ("随机应变上限和剩余各加一\n2/3 → 3/4" if lang == "zh" else "Wits cap and Wits left +1 each\n2/3 → 3/4"), "%s：前后值" % lang)
		var done_before := lv.picks_done
		var taken := lv.taken.size()
		(card as Button).pressed.emit()
		t.eq([P07EncounterActions.chances(run), lv.picks_done, lv.taken.size()], [Vector2i(3, 4), done_before + 1, taken], "%s：3/4，这一次算选过，不发普通牌" % lang)
		R._free(g)
	UiText.lang = was


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-16 · 开关关着：战前屏仍是「退回」，选牌框没有角色牌")
	var g := _start(root, false)
	t.not_null(g, "出发")
	if g == null:
		return
	var flow: GameFlow = g.flow
	var run := flow.run
	var target := _nearest(run)
	t.check(Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点")
	var pre = g.overlay()
	t.is_null(pre.escape_button(), "没有「逃跑」")
	t.is_null(pre.chances_label(), "没有随机应变那一行")
	t.not_null(pre.retreat_button(), "「退回」照旧")
	pre.retreat()
	Support.settle(flow)
	run.use_skill(P07EncounterActions.AMBUSH)
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(lv.level() + 1)) - lv.xp + 0.001, &"test")
	var map = g.base()
	map.show_level_pick()
	var panel: LevelPickPanel = map.level_pick_panel()
	t.check(panel != null and not panel.role_box.visible, "选牌框没有角色牌")
	R._free(g)


static func frame_narrow(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-16 A2 · 窄版面（大字号）：偷袭收进「行动 3/3」，逃跑留在角上；中字号不收（中英各一次）")
	var was := UiText.lang
	var scale_was := UiTheme.text_scale
	for lang in ["zh", "en"]:
		for wide in [false, true]:
			var g := _start(root, true)
			if g == null:
				t.check(false, "出发")
				continue
			# QA-Action-Menu：建场时窗口按设置重设（图形环境 1600×900，逻辑宽 1777，大字号也算宽）—— 建好再定窗口、核实际有效宽度
			var size_was := root.size
			root.size = Vector2i(1600, 1000)
			UiText.lang = lang
			UiTheme.text_scale = 1.125 if wide else 1.25     # 只改版面判断用的倍率（不重填主题）
			var eff := root.get_visible_rect().size.x / UiTheme.text_scale
			t.eq(eff < NARROW_W, not wide, "%s：有效宽 %.0f（%s 1400）" % [lang, eff, "≥" if wide else "<"])
			var flow: GameFlow = g.flow
			var target := _nearest(flow.run)
			t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点")
			var pre = g.overlay()
			t.eq(pre.narrow() if pre != null else wide, not wide, "%s：战前屏按实际宽度判窄 = %s" % [lang, not wide])
			var menu: P07EncounterActionsMenu = pre.actions_menu() if pre != null else null
			var esc: IconButton = pre.escape_button() if pre != null else null
			if wide:
				t.is_null(menu, "%s 中字号：不收" % lang)
				t.check(pre != null and pre.ambush_button() != null and pre.ambush_button().get_parent().name != "ActionList", "偷袭在原处")
			else:
				t.not_null(menu, "%s 大字号：有「行动」" % lang)
				if menu != null:
					t.eq([menu.key().text, menu.opened(), menu.held().size()], [P07EncounterActions.tx("actions") % [3, 3], false, 2], "「行动 3/3」收着，里面两个（L1-17 起有偷取）")
					t.eq(menu.held(), [pre.steal_button(), pre.ambush_button()] as Array[Control], "里面是偷取、偷袭")
					t.check(esc != null and esc.get_parent() == menu.get_parent() and esc.get_parent().get_child(0) == menu, "逃跑留在角上，「行动」在它上面")
					t.check(not (pre.chances_label() as Label).get_parent().visible, "随机应变那一行让位")
					menu.key().pressed.emit()
					t.check(menu.opened(), "按下展开")
			UiTheme.text_scale = scale_was
			R._free(g)
			root.size = size_was
	UiTheme.text_scale = scale_was
	UiText.lang = was


const NARROW_W := 1400.0
