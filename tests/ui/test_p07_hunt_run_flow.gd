## P07-L1-03 正式流程（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开）：
## 狩猎没有牌组，万神院里是「神殿尚未落成」（[method Pantheon.temple_ready]），出发页选不了 —— 出发不奉神，
## 出生点 7 上走局内改信（[method RunState.select_faith]，背包信仰键 / 神坛改信最后走的同一处）改奉狩猎 → 依次打图上的普通战斗，直到有一场拆到第一档 → 本局记下线索（和那场战记里那条一致、战记里写出来）→
## 普通选牌框下附「分标」（复述线索）→ 跳过：三张牌不变、同一时机重开不再弹 → 下一次接受 → 走到下一处战斗点的战前屏：
## 多一枚「分标」键，弹选择预览（主目标照原推荐、副目标只列实有的、保留 / 放弃 / 改为），「确认分标」灰着、写「本场仍照原拆解。」。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_hunt_run"
const HUNT := &"hunt"


static func _clue_of(r: BattleResult) -> Dictionary:
	if r == null:
		return {}
	for raw in r.log:
		var e := raw as BattleEvent
		if e.side == 0 and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == HuntDismantle.CLUE_KEY:
			return e.payload
	return {}


## 下一处还没去过、有敌人的普通战斗点（离当前最近的）
static func _next_battle(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]):
				best = id
	return best


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-03 · 正式背包：奉狩猎 → 实战拆到第一档记线索 → 选牌附「分标」→ 跳过不重弹 → 下次接受 → 战前屏「分标」预览，确认灰着")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	t.check(not Pantheon.temple_ready(HUNT), "狩猎神殿尚未落成：出发页选不了（缺口，交 Codex）")
	var run := Formal.depart(g, int(R.ROUTE["seed"]))
	t.not_null(run, "出发（不奉神）")
	if run == null:
		R._free(g)
		return
	t.eq([run.hunt_run.get("run_key", ""), run.hunt_run.get("faith", ""), run.hunt_run.get("clue", null)], [run.run_id, "", {}], "候选开关开着：出发建了本局状态（还没奉狩猎）")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点 %d" % R.ROUTE["entry"])
	t.eq(run.select_faith(HUNT), "", "地图上改奉狩猎")
	t.eq([run.active_faith_id(), run.hunt_run["faith"]], [HUNT, "hunt"], "有效奉狩猎，状态跟着记")
	# 实战：拆到第一档
	var clue := {}
	var fought := 0
	var result: BattleResult = null
	while clue.is_empty() and fought < 4:
		fought += 1
		var p := R._battle(g, flow, run)
		if p.is_empty():
			break
		result = p.get("result", null)
		clue = _clue_of(result)
		Support.settle(flow)
	t.check(not clue.is_empty(), "第 %d 场真实战斗拆到第一档" % fought)
	if clue.is_empty():
		R._free(g)
		return
	var kept: Dictionary = run.hunt_run["clue"]
	t.eq([kept.get("mark", ""), kept.get("value", -1), kept.get("others", [])], [clue["mark"], clue["value"], clue["others"]], "本局记下的线索和那场战记里那条一致")
	t.eq(int(run.hunt_run["clues"]), 1, "见过一次")
	var said := false
	for l in BattleNarrator.lines(result, ["a", "b"]):
		said = said or BattleNarrator.plain(l).contains(HuntDismantle.clue_text(clue))
	t.check(said, "战记里写出来：%s" % HuntDismantle.clue_text(clue))
	# 普通选牌：附分标 → 跳过
	var map = g.base()
	var lv := LevelModule.of(run)
	R._to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	t.is_null(map.earth_trial_box(), "奉狩猎：不附大地那块")
	var box: P07HuntRunBox = map.hunt_run_box()
	t.not_null(box, "选牌框下附「分标」")
	var offer_before := lv.offer()
	var rng_before := run.rng.to_dict()
	if box != null:
		var clue_l := box.find_child("HuntClue", true, false) as Label
		t.eq(clue_l.text if clue_l != null else "", P07HuntRun.tx("clue") % HuntDismantle.clue_text(clue), "复述上次见到的线索")
		t.not_null(box.find_child("HuntAccept", true, false), "「试用」键")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(run.rng.to_dict(), rng_before, "附分标、跳过不动局内随机流")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.hunt_run_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	# 下一次：接受
	R._to_normal_pick(lv)
	map.show_level_pick()
	box = map.hunt_run_box()
	t.not_null(box, "下一次普通选牌：再附")
	if box != null:
		box.answer(true)
	t.check(P07HuntRun.active(run), "接受：本趟有效")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	Support.settle(flow)
	# 战前屏
	var target := _next_battle(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到下一处战斗点 %d" % target)
	var pre = g.overlay()
	t.check(pre != null and pre.screen == GameFlow.Screen.PREBATTLE, "到了战前屏")
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		R._free(g)
		return
	t.not_null(pre.hunt_button(), "多一枚「分标」键")
	var pick: P07HuntRunPick = pre.open_hunt_pick()
	t.not_null(pick, "弹选择预览")
	if pick != null:
		var foe := P07HuntRun.foe_of(run)
		var expect := P07HuntRun.plan(foe)
		t.eq(pick.current["main"], String(HuntDismantle.recommended(foe)), "主目标照原推荐：%s" % pick.current["main"])
		var main_l := pick.find_child("HuntMain", true, false) as Label
		t.eq(main_l.text if main_l != null else "", P07HuntRun.tx("main") % UiText.t("hunt.mark_" + String(expect["main"])), "主目标那一行")
		if String(expect["reason"]) == P07HuntRun.REASON_OK:
			var keys := pick.find_children("HuntSecond_*", "Button", true, false)
			t.eq(keys.size(), (expect["options"] as Array).size(), "副目标一枚一键，只列实有的（%s）" % [expect["options"]])
			var other := String((expect["options"] as Array)[-1])
			pick.select(other)
			t.eq(pick.current["second"], other, "换副目标")
			t.check(pick.text().contains(P07HuntRun.tx("get") % [UiText.t("hunt.mark_" + other), int(expect["stage2"])]), "改为那一行跟着换")
			var ok := pick.find_child("HuntConfirm", true, false) as Button
			t.check(ok != null and ok.disabled, "「确认分标」灰着（二线判定未接通）")
			t.check(pick.find_child("HuntPending", true, false) != null, "写「本场仍照原拆解。」")
		else:
			t.check(pick.text().contains(P07HuntRun.tx(String(expect["reason"]))), "只有一种 / 只能暴露：说清照原拆解（%s）" % expect["reason"])
		var before_spec := JSON.stringify(run.to_dict())
		pre.close_hunt_pick()
		t.eq(JSON.stringify(run.to_dict()), before_spec, "看预览不改局内状态")
	R._free(g)


static func frame_pick_panel(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-03 · 预览面板：护甲 + 恢复 + 武器的对手 → 主护甲，副目标两键（恢复、攻击节奏），换副目标跟着换行；确认灰着；收起")
	var was := UiText.lang
	UiText.lang = "zh"
	var T := load("res://tests/run/test_p07_hunt_run.gd")
	var foe := CombatantRuntime.from_spec(T._foe(100.0, 20.0, true), 1)
	var pick := P07HuntRunPick.new(null, foe)
	root.add_child(pick)
	t.eq([pick.current["reason"], pick.current["main"], pick.current["second"]], ["ok", "armor", "regen"], "主护甲、副默认恢复")
	var keys := pick.find_children("HuntSecond_*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	t.eq(keys, ["恢复", "攻击节奏"], "副目标两键，暴露不列")
	t.eq(pick.find_children("HuntPlanLine*", "Label", true, false).map(func(l: Label) -> String: return l.text),
		["保留：护甲第一档（第 3 点）", "放弃：护甲第二档的加深（第 6 点）", "改为：恢复第一档（第 6 点）"], "保留 / 放弃 / 改为")
	(pick.find_child("HuntSecond_tempo", true, false) as Button).pressed.emit()
	t.eq(pick.current["second"], "tempo", "点攻击节奏：换副目标")
	t.check(pick.text().contains("改为：攻击节奏第一档（第 6 点）"), "改为那一行跟着换")
	var ok := pick.find_child("HuntConfirm", true, false) as Button
	t.check(ok != null and ok.disabled, "「确认分标」灰着")
	var note := pick.find_child("HuntPending", true, false) as Label
	t.eq(note.text if note != null else "", "本场仍照原拆解。", "写明本场照原拆解")
	var shut := [false]
	pick.closed.connect(func() -> void: shut[0] = true)
	(pick.find_child("HuntClose", true, false) as Button).pressed.emit()
	t.check(shut[0], "「收起」")
	pick.free()
	UiText.lang = was
