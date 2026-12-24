extends RefCounted

const U := preload("res://tests/ui/test_q40_supply_race.gd")
const S := U.S

static func frame_routes(t: TestCase, root: Window) -> void:
	t.begin("Q44 真实战败、休整与撤离")
	for ruins in [true, false]:
		for mode in ["skip", "rest", "invalid"]:
			var rest: bool = mode != "skip"
			var game = U.Setup._game(root, "q44")
			_trip(t, game, ruins, rest, mode == "invalid")
			game.free()
			S.cleanup("q44")


static func _trip(t: TestCase, game, ruins: bool, rest: bool, invalid: bool) -> void:
	var f: GameFlow = game.flow
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == (&"free_mode" if ruins else &"clockwork_hourglass"):
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(138 if ruins else 2)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false, "正式出发")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	if not ruins:
		r.wallet.balance = 100  # 沙漏付费出口夹具
	var full := r.vitality.current
	r.player_baseline = CombatantBaseline.with_hp(1)
	for step in ([1] if ruins else [2, 6]):
		t.check(f.step_to(step), "前往战点")
		S.settle(f)
	var before := r.vitality.current
	var elapsed := r.travel.clock.total
	var route := r.travel.history.duplicate()
	var counters := [r.travel.distance, r.travel.exploration, r.travel.paid_steps]
	print("Q44 ", r.chapter.id, " rest=", rest, " ", route, " vit ", full, " -> ", before, " time ", elapsed, " left ", CountdownModule.of(r).left())
	t.eq(before, full - 1, "真实战败扣探索体力")
	if rest:
		var m = game.base()
		if m.revealing():
			m.finish_reveal()
		if m.rules_open():
			m.close_rules()
		m._view.finish_hop()
		m._view.finish_land()
		m._process(0.1)
		var btn: RestKey = m._field_rest_button
		if btn == null or not btn.is_visible_in_tree() or btn.disabled:
			print("unavailable ", f.field_rest_preview(), " ", r.current_node().is_visited())
			t.check(false, "地图入口可用")
			return
		print("preview ", btn.tip_words())
		if invalid:
			if not ruins:
				var cd := CountdownModule.of(r)
				var closing := r.map.get_node(cd.closing_extract_id())
				r.travel.clock.spend(cd.left() - PaidExtracts.closes_at(closing) - 1)
				var observed := r.travel.clock.total
				var old := btn.tip_words()
				btn.pressed.emit()
				print("stale ", old, " now ", btn.tip_words(), " used ", r.field_rest_used, " time ", observed, " -> ", r.travel.clock.total)
				t.check(not r.field_rest_used and observed == r.travel.clock.total and before == r.vitality.current and btn.tip_words() != old, "提示已变只刷新")
				t.check(btn.closing and int(m._field_rest_preview["closing_extract"]) == closing.id, "预告关闭的出口")
				btn.pressed.emit()
				t.check(r.field_rest_used and cd.extract_closed(closing) and r.travel.clock.total == observed + 2, "复核后点击才关闭出口")
				return
			var good := f.save_path
			f.save_path = "user://q44-missing-folder/nosave.json"
			t.check(not f.field_rest(), "写盘失败")
			f.save_path = good
			r = f.run
			t.check(m._run == r and m._view.graph == r.map and not r.field_rest_used, "地图绑定回滚的局")
			t.check(elapsed == r.travel.clock.total and before == r.vitality.current, "完整回滚")
			f.newer_slot = 1
			var ok := f.field_rest()
			print("readonly ", ok, " ", r.field_rest_used, " time ", elapsed, " -> ", r.travel.clock.total)
			t.check(not ok and not r.field_rest_used and elapsed == r.travel.clock.total and before == r.vitality.current, "只读不提交")
			return
		btn.pressed.emit()
		t.check(r.field_rest_used and not f.field_rest(), "连点不重复")
		t.check(f.save_and_quit() and f.continue_run(), "存退续玩")
		r = f.run
		t.check(r.field_rest_used and not f.field_rest(), "读档不刷新")
	t.eq(r.travel.history, route, "位置不变")
	t.eq([r.travel.distance, r.travel.exploration, r.travel.paid_steps], counters, "无移动收益、不动免费步")
	t.eq(r.travel.clock.total, elapsed + (2 if rest else 0), "时间只扣一次")
	t.eq(r.vitality.current, before + int(rest), "只回一点")
	for step in ([10, 9] if ruins else [7, 10, 12, 14, 17, 20]):
		if not f.step_to(step):
			print("blocked ", step, " ", r.travel.history, " screen ", f.screen, " vit ", r.vitality.current)
			t.check(false, "前往出口")
			return
		if r.current_node().type == &"extract":
			print("home ", r.travel.history, " vit ", r.vitality.current, " left ", CountdownModule.of(r).left())
			t.check(f.extract() and f.result != null and f.result.is_extracted(), "成功回营")
			return
		S.settle(f)
	t.check(false, "未到出口")


static func frame_contact(t: TestCase, root: Window) -> void:
	t.begin("Q44 超重等待引发一次猎手接触")
	var game = U.Setup._game(root, "q44hunter")
	var f: GameFlow = game.flow
	var r := U._start(t, game, 138, 3)
	r.player_baseline = CombatantBaseline.with_hp(1)
	t.check(f.step_to(1), "战斗")
	S.settle(f)
	if not r.hunters.has_spawned:
		r.hunters.spawn()
	var h := r.hunters.alive()[0]
	h.node_id = r.travel.current_id
	h.guarding = true  # 接触夹具，不让猎手在本回合走远
	r.travel.action_cost_mult = 2
	r.travel.free_step_every = 1
	r.travel.paid_steps = 1
	var calls := []
	r.stepped.connect(func(id, reason): calls.append([id, reason]))
	var time := r.travel.clock.total
	var vit := r.vitality.current
	var pos := r.travel.current_id
	t.check(f.field_rest(), "等待可提交")
	print("Q44 hunter ", r.events.pending, " steps ", calls, " clock ", time, " -> ", r.travel.clock.total, " screen ", f.screen)
	t.eq(calls, [[pos, &"wait"]], "一次等待")
	t.eq(r.travel.clock.total, time + 2, "超重仍只扣二")
	t.eq(r.vitality.current, vit + 1, "接触前回复")
	t.check(r.travel.next_step_free() and r.travel.paid_steps == 1, "免费步保留")
	t.check(f.screen == GameFlow.Screen.EVENT and r.events.pending.get("hunter") == h.uid, "猎手照常接触")
	t.check(not f.field_rest(), "待选不可再用")
	var uid := h.uid
	t.check(f.save_and_quit() and f.continue_run(), "接触续玩")
	t.check(f.run.field_rest_used and f.run.events.pending.get("hunter") == uid, "待决接触与已用状态一起恢复")
	t.eq(f.run.travel.clock.total, time + 2, "续玩没再花时间")
	game.free()
	S.cleanup("q44hunter")


static func frame_terminal(t: TestCase, root: Window) -> void:
	t.begin("Q44 等待致死不回滚")
	var game = U.Setup._game(root, "q44terminal")
	var f: GameFlow = game.flow
	var r := U._start(t, game, 138, 0)
	r.player_baseline = CombatantBaseline.with_hp(1)
	t.check(f.step_to(1), "战败")
	S.settle(f)
	r.travel.waited.connect(func(_cost):
		r.vitality.spend(r.vitality.current, &"erosion")
		r.fail(&"vitality_depleted"), CONNECT_ONE_SHOT)
	f.field_rest()
	print("terminal ", f.screen, " result ", f.result != null)
	t.check(f.result != null and not f.result.is_extracted(), "等待致死进入战败结算")
	t.eq(r.vitality.current, 0, "不复活")
	game.free()
	S.cleanup("q44terminal")
