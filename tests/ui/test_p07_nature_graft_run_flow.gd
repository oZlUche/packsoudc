## P07-L1-11 正式流程（Godot 4.7.1，安德烈乌斯 7×6，种子 38，候选开关开，出发页奉自然）：
## 依次打图上的战斗，直到有一场治疗实际回上的生命给了至少两层新生、写了接枝线索 → 本局记下（和战记那条一致，战记写出来）→
## 普通选牌框下附「接枝」（复述那一笔、按它说清自留几层、让出几层）→ 跳过：三张牌不变、局内随机流不动、同一时机重开不再弹 →
## 读档后下一次普通选牌再附 → 接受：本趟有效、存盘、之后不再放线索规则 → 改信离开自然：试用作废、不再附。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Clue := preload("res://core/run/p07/p07_nature_graft_run_clue.gd")
const PREFIX := "p07_nature_graft_run"
const NATURE := &"nature"


## 打一处还没去过的战斗点（普通战斗先，其次精英），返回进战斗屏的载荷
static func _battle(g: Node, flow: GameFlow, run: RunState) -> Dictionary:
	var node: MapNode = null
	for kind in [&"battle", &"elite"]:
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if node == null and n.type == kind and not n.is_visited() and EnemyKit.has_enemy(n.content):
				node = n
	if node == null:
		return {}
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	run.events.fight_content(node, node.type, node.content)
	flow._flush()
	flow.screen_changed.disconnect(grab)
	var screen = g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().skip_to_end()
	return payload


static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07SunRun.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


## 此刻编出来的本方有几条线索规则
static func _clue_rules(run: RunState) -> int:
	var n := 0
	for r in run.compile_player(true).set_rules:
		if Clue.of(r) != null:
			n += 1
	return n


static func _disk(flow: GameFlow) -> Dictionary:
	var disk := JSON.parse_string(FileAccess.get_file_as_string(flow.save_path)) as Dictionary
	return ((disk.get("run", disk) as Dictionary).get("nature_graft_run", {}) as Dictionary) if disk != null else {}


## 出发奉自然、走到出生点，打到写出线索为止：{g, flow, run, clue, result, fought}（出发失败 = 空）
static func depart_to_clue(t: TestCase, root: Window) -> Dictionary:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	t.check(Formal.open_temple(flow, NATURE), "自然神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, NATURE)
	t.not_null(run, "出发奉自然")
	if run == null:
		R._free(g)
		return {}
	t.eq([run.active_faith_id(), run.nature_graft_run.get("run_key", ""), run.nature_graft_run.get("faith", ""), run.nature_graft_run.get("clue", null)],
		[NATURE, run.run_id, "nature", {}], "候选开关开着：出发建了本局状态")
	t.check(flow.pick_spawn(int(R.ROUTE["entry"])), "出生点 %d" % R.ROUTE["entry"])
	t.eq(_clue_rules(run), 1, "还没接受：编出来的本方自然规则后一条线索规则")
	var clue := {}
	var fought := 0
	var result: BattleResult = null
	while clue.is_empty() and fought < 6 and not run.is_over():
		fought += 1
		var p := _battle(g, flow, run)
		if p.is_empty():
			break
		result = p.get("result", null)
		clue = P07NatureGraftRun.clue_in(result)
		Support.settle(flow)
	return {"g": g, "flow": flow, "run": run, "clue": clue, "result": result, "fought": fought}


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-11 · 正式背包：奉自然 → 实战写接枝线索 → 选牌附「接枝」说清自留与让出 → 跳过不重弹 → 读档再附 → 接受存盘、线索规则撤下 → 改信作废")
	var s := depart_to_clue(t, root)
	if s.is_empty():
		return
	var g: Node = s["g"]
	var flow: GameFlow = s["flow"]
	var run: RunState = s["run"]
	var clue: Dictionary = s["clue"]
	var result: BattleResult = s["result"]
	t.check(not clue.is_empty(), "第 %d 场真实战斗写了接枝线索" % int(s["fought"]))
	if clue.is_empty() or run.is_over():
		R._free(g)
		return
	t.check(int(clue["n"]) >= 2 and int(clue["actual"]) > 0 and int(clue["rated"]) >= int(clue["actual"]) and String(clue["reason"]) in ["heal", "regen"],
		"那一笔：真实回上生命、至少两层（%d 层）" % int(clue["n"]))
	var renewal := P07NatureGraft.stacks_of(result.log, 0, NatureCycle.RENEWAL)
	var gains := renewal.filter(func(r: Array) -> bool: return int(r[1]) > 0).map(func(r: Array) -> int: return int(r[1]))
	t.check(gains.has(int(clue["n"])), "同一场里真有一次新生正好加了 %d 层（%s）" % [int(clue["n"]), str(gains)])
	var kept: Dictionary = run.nature_graft_run["clue"]
	t.eq([kept.get("n"), kept.get("rated"), kept.get("actual"), kept.get("move"), int(run.nature_graft_run["clues"])],
		[int(clue["n"]), int(clue["rated"]), int(clue["actual"]), int(clue["move"]), 1], "本局记下的和那场战记里那条一致")
	var head := P07NatureGraftRunText.log_text(clue)
	var said := ""
	for l in BattleNarrator.lines(result, ["a", "b"], [CombatantSpec.item_names(null, flow.items), {}]):
		if BattleNarrator.plain(l).contains(head):
			said = BattleNarrator.plain(l)
	t.check(said != "", "战记里写出来：%s" % said)
	var map = g.base()
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var box: P07NatureGraftRunBox = map.nature_graft_run_box()
	t.not_null(box, "选牌框下附「接枝」")
	var offer_before := lv.offer()
	var rng_before := run.rng.to_dict()
	if box != null:
		var clue_l := box.find_child("GraftClue", true, false) as Label
		t.eq(clue_l.text if clue_l != null else "", P07NatureGraftRun.tx("clue") % P07NatureGraftRun.clue_line(kept), "复述上次见到的那一笔")
		var pv := box.find_child("GraftPreview", true, false) as Label
		var parts := P07NatureGraft.split(int(kept["n"]))
		t.eq(pv.text if pv != null else "", P07NatureGraftRun.tx("preview") % [int(parts["keep"]), int(parts["move"])], "按那一笔：自留几层、让出几层")
		box.answer(false)
	t.eq(lv.offer(), offer_before, "跳过：三张牌不变")
	t.eq(run.rng.to_dict(), rng_before, "附接枝、跳过不动局内随机流")
	t.check(not P07NatureGraftRun.active(run), "跳过不消耗、不生效")
	map.close_level_pick()
	map.show_level_pick()
	t.is_null(map.nature_graft_run_box(), "同一时机重开：不再弹")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	flow.save()
	t.eq(P07NatureGraftRun.load_state(_disk(flow)), run.nature_graft_run, "存盘的接枝状态读回一致")
	_to_normal_pick(lv)
	map.show_level_pick()
	box = map.nature_graft_run_box()
	t.not_null(box, "下一次普通选牌：再附")
	if box != null:
		box.answer(true)
	t.check(P07NatureGraftRun.active(run), "接受：本趟有效")
	t.eq(String(_disk(flow).get("trial_run", "")), run.run_id, "接受即存盘")
	t.eq(_clue_rules(run), 0, "接受后：不再放线索规则")
	map.level_pick_panel().choose(0)
	map.close_level_pick()
	t.eq(run.select_faith(&"sun"), "", "地图上改奉日神")
	t.check(not P07NatureGraftRun.active(run) and String(run.nature_graft_run["trial_run"]) == "", "改信离开自然：本趟试用作废")
	_to_normal_pick(lv)
	map.show_level_pick()
	t.is_null(map.nature_graft_run_box(), "不奉自然：不附")
	map.close_level_pick()
	R._free(g)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-11 · 候选开关关着：出发不建状态、不放线索规则、普通选牌不附")
	var g := Formal.game(root, PREFIX + "_off")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = false
	t.check(Formal.open_temple(flow, NATURE), "自然神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, NATURE)
	t.not_null(run, "出发奉自然")
	if run == null:
		R._free(g)
		return
	t.eq([run.nature_graft_run, _clue_rules(run), run.to_dict().has("nature_graft_run")], [{}, 0, false], "没有状态、没有线索规则、存档不写键")
	R._free(g)
