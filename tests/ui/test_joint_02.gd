## JOINT-02（docs/plans/2026-12-15-joint-rewards.md 第一节）：行路图、一锅两吃、避难小径。
## 服务已取消，这里守的是旧存档那一趟：一局一次；标的步数和走出来的一样；留着的饭不带出图；新的一局什么都没有
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T4 := preload("res://tests/ui/test_faction_04.gd")
const J := preload("res://core/meta/joint_services.gd")
const Old := preload("res://tests/run/joint_old.gd")


static func _reps(n: int) -> Dictionary:
	return {"legion": n, "cartographers": n, "greylamp": n, "growers": n}


static func frame_gone(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 联合服务取消：声望再高，出征页只有专精，出发也没有这个模块；旧档记的「沿用上次」读档就清掉")
	var game = F._game(root, _reps(100))
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	setup.open_bar(setup.BAR_SPECIALTY)
	t.check(setup._spec_picker.is_visible_in_tree() and setup.find_child("Tab_joint", true, false) == null, "没有第二页")
	t.check(setup.hire(&"legion"), "专精照雇")
	var run: RunState = F._depart(t, game, setup)
	t.check(SpecialtyModule.of(run) != null and JointModule.of(run) == null and not RunSave.to_text(run).contains("\"joint\""), "局里、存档里都没有")
	var old := flow.meta.commissions.to_dict()
	old["perks"] = {"joint": "waybill", "imprint": {"want": "flame_fang"}, "fair": 1}
	t.eq(CommissionBook.from_dict(old).perks, {"fair": 1}, "只清这两键")
	F._close(game)


static func frame_old_save(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 旧存档：从磁盘接着玩，那一趟照旧能用一次；结算以后再出发就没有了")
	var got := _go(t, root, 75, J.WAYBILL)
	var game = got[0]
	var flow: GameFlow = game.flow
	t.check(flow.save(), "存下")
	flow.to_main_menu()
	t.check(flow.continue_run(), "继续")
	var mod := JointModule.of(flow.run)
	t.check(mod != null and mod.service == J.WAYBILL and mod.tier == 3 and not mod.used, "还带着，没用过")
	t.check(game.base()._joint_key != null and game.base()._joint_key.visible, "地图上有那颗键")
	t.check(mod.mark([int(mod.places()[0]["node"])] as Array[int]), "用掉")
	t.check(flow.save(), "再存")
	flow.to_main_menu()
	t.check(flow.continue_run() and JointModule.of(flow.run).used and not JointModule.of(flow.run).alive(), "用过的不重置")
	F._end(t, game, false)
	var setup = F._setup(game)
	t.check(JointModule.of(F._depart(t, game, setup)) == null, "下一趟没有")
	F._close(game)


## 一路走过去，数走了几下
static func _walk(run: RunState, to: int) -> int:
	var n := 0
	while run.travel.current_id != to and n < 40:
		var there := MapNavigator.distance_map(run.map, to)
		var next := -1
		for id in run.map.neighbors(run.travel.current_id):
			if there.has(id) and int(there[id]) < int(there[run.travel.current_id]):
				next = id
		run.travel.moved.emit(MoveIntent.step(run.travel.current_id, next, 1), true)     # 【构造】只走路，不进点
		run.travel.current_id = next
		n += 1
	return n


static func _go(t: TestCase, root: Window, rep: int, service: StringName) -> Array:
	var game = F._game(root, _reps(rep))
	var setup = F._setup(game)
	var run: RunState = F._depart(t, game, setup)
	Old.board(game, run, service, Old.tier_of(rep))
	return [game, run]


static func frame_waybill(t: TestCase, root: Window) -> void:
	for rep in [35, 55, 75]:
		t.begin("JOINT-02 · 行路图走一趟（%d）" % rep)
		var got := _go(t, root, rep, J.WAYBILL)
		var game = got[0]
		var run: RunState = got[1]
		var mod := JointModule.of(run)
		var map = game.base()
		var places := mod.places()
		t.check(places.size() >= 2, "看得见的资源点 %d 处" % places.size())
		run.travel.action_cost_mult = 2     # 【构造】超重一档
		map.use_joint()
		var panel: JointPanel = map.joint_panel()
		t.check(panel != null and not panel.numbers.is_empty(), "小纸片翻开，图上写着编号")
		t.eq(String(map.map_view().store_labels.get(int(places[0]["node"]), "")), "1", "编号对得上")
		panel.toggle(int(places[1]["node"]))
		panel.toggle(int(places[0]["node"]))
		t.eq(panel.chosen.size(), 1 if rep == 35 else 2, "一档一处，二档两处")
		panel._mark()
		t.check(map.joint_panel() == null and mod.used and not map._joint_key.visible, "标上就收，一局一次")
		t.check(not mod.mark([int(places[0]["node"])] as Array[int]), "再标不行")
		for m in mod.marks:
			t.eq(int(m["extra"]) != -2, rep == 75, "三档才写多花多少：%s" % mod.line_of(m))
			t.check(String(map.map_view().store_labels.get(int(m["node"]), "")).contains(mod.line_of(m)), "写在图上")
			var goal := RoadSketchModule.nearest_exit(run, int(m["node"]))
			if rep == 75 and int(m["extra"]) >= 0:
				t.check(int(m["extra"]) >= int(m["exit"]), "倒计时翻倍：至少多花一步一点")
			run.travel.current_id = int(m["node"])
			t.eq(_walk(run, int(goal["id"])), int(m["exit"]), "走出来也是这么多步")
		var back := RunSave.from_text(RunSave.to_text(run), game.flow.items, game.flow.enemies, game.flow.sets)
		t.eq(JSON.stringify(JointModule.of(back).to_dict()), JSON.stringify(mod.to_dict()), "读档一样")
		back.dispose()
		F._close(game)


static func frame_refuge(t: TestCase, root: Window) -> void:
	for rep in [35, 55, 75]:
		t.begin("JOINT-02 · 避难小径走一趟（%d）" % rep)
		var got := _go(t, root, rep, J.REFUGE)
		var game = got[0]
		var run: RunState = got[1]
		var mod := JointModule.of(run)
		var places := mod.places()
		var ids: Array[int] = []
		for p in places.slice(0, mod.room()):
			ids.append(int(p["node"]))
		t.check(mod.mark(ids), "标上 %d 处" % ids.size())
		var goal := RoadSketchModule.nearest_exit(run, ids[0])
		t.eq(mod.line_of(mod.marks[0]).contains(UiText.t("joint.exit") % int(goal["steps"])), rep >= 55, "二档才写到撤离点几步")
		var want := RoadSketchModule.unknown_between(run, ids[0], int(goal["id"]))
		if want == null:     # 【构造】回程上放一个未知点
			for n in run.map.neighbors(ids[0]):
				if int(MapNavigator.distance_map(run.map, int(goal["id"])).get(n, 99)) == int(goal["steps"]) - 1 and n != int(goal["id"]):
					want = run.map.get_node(n)
					want.type = &"random"
					want.content.erase("resolved_type")
					break
		t.eq(_walk(run, ids[0]), int(places[0]["steps"]), "走过去也是这么多步")
		if want != null:
			t.eq(not JointServices.is_unknown(want), rep == 75, "三档走到了才看清回程上一处")
		t.eq(mod.scouted, rep == 75, "只有三档")
		F._close(game)


static func frame_refuge_told(t: TestCase, root: Window) -> void:
	t.begin("JOINT-02 · 避难小径：勘探员指过的休息点不再列")
	var game = F._game(root, _reps(55))
	var setup = F._setup(game)
	t.check(setup.hire(&"cartographers", &"rest"), "雇了")
	var run: RunState = F._depart(t, game, setup)
	Old.ride(run, J.REFUGE, 2)
	var told := int(SpecialtyModule.of(run).hints[0]["to"])
	t.check(not JointModule.of(run).places().any(func(p: Dictionary) -> bool: return int(p["node"]) == told), "同一条情报不重复标")
	F._close(game)


static func _give(flow: GameFlow, run: RunState, id: StringName) -> int:
	var inst := ItemInstance.create(flow.items.get_def(id))
	return inst.uid if run.board.try_add(inst, true) else -1


static func frame_hotpot(t: TestCase, root: Window) -> void:
	for rep in [35, 55, 75]:
		t.begin("JOINT-02 · 一锅两吃走一趟（%d）" % rep)
		var got := _go(t, root, rep, J.HOTPOT)
		var game = got[0]
		var run: RunState = got[1]
		var flow: GameFlow = game.flow
		var mod := JointModule.of(run)
		t.eq(mod.why_not(), UiText.t("joint.at_rest"), "不在休息点用不了")
		var rests := T4._rests(run)
		run.travel.current_id = rests[0]
		t.eq(mod.why_not(), UiText.t("joint.need_food"), "没有食材")
		var a := _give(flow, run, &"black_bean")
		var b := _give(flow, run, &"black_bean")
		t.eq(mod.why_not(), UiText.t("joint.need_food"), "要两种")
		var c := _give(flow, run, &"sour_wheat")
		t.eq(mod.dishes().size(), 2 if rep == 35 else 3, "几样可换")
		t.eq(mod.cook([a, b] as Array[int], &"ration"), "", "同一种两份不收")
		if rep == 35:
			t.eq(mod.cook([a, c] as Array[int], &"roast_meat_0"), "", "二档才有烤肉块")
		t.eq(mod.cook([a, c] as Array[int], &"ration", true) != "", rep == 75, "三档才能留")
		var food := FoodModule.of(run)
		if rep == 75:
			t.check(food.entries.is_empty() and mod.kept == &"ration" and mod.eat_kept() == "", "留着，原地吃不了")
			var back := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
			t.eq(JointModule.of(back).kept, &"ration", "读档还留着")
			back.dispose()
			run.travel.current_id = rests[1]
			t.check(mod.eat_kept() != "" and mod.kept == &"", "下一处休息点吃掉")
		else:
			t.check(mod.cook([a, c] as Array[int], &"ration") != "", "当场吃")
		t.eq(food.entries.size(), 1, "吃了一份")
		t.eq(StringName(String(food.entries[0]["id"])), &"ration", "是口粮")
		t.check(run.board.get_item(a) == null and run.board.get_item(c) == null and run.board.get_item(b) != null, "收了两种，多的不动")
		t.check(mod.used and mod.cook([b, a] as Array[int], &"ration") == "", "一局一次")
		F._close(game)


static func frame_kept_not_home(t: TestCase, root: Window) -> void:
	t.begin("JOINT-02 · 留着的饭没吃完：撤离不带出去")
	var got := _go(t, root, 100, J.HOTPOT)
	var game = got[0]
	var run: RunState = got[1]
	var mod := JointModule.of(run)
	run.travel.current_id = T4._rests(run)[0]
	var a := _give(game.flow, run, &"black_bean")
	var c := _give(game.flow, run, &"sour_wheat")
	t.check(mod.cook([a, c] as Array[int], &"vegetable_soup", true) != "", "留一份")
	F._end(t, game, true)
	t.eq(F._count(game.flow, &"vegetable_soup"), 0, "仓库里没有")
	F._close(game)
