extends RefCounted

const Ref := preload("res://tests/ui/test_q30_hourglass.gd")
const S := Ref.S
const Q := Ref.Q
const U := StatMath.ONE

static func frame_station(t: TestCase, root: Window) -> void:
	t.begin("Q115 · 正式准备、地图、续玩与回营")
	for mode in ["heavy", "fast", "control", "reverse", "leave", "fresh", "passing", "cancel", "clock"]:
		var game = Ref.Setup._game(root, "q115")
		_trip(t, game, mode)
		game.free()
		S.cleanup("q115")

static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	f.meta.core_clears.append(&"clockwork_hourglass")
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"clockwork_hourglass":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(5 if mode == "clock" else 2)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false, "出发")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var n := Q._core(r)
	if mode == "clock":
		t.eq(n.content.enemy, "great_clock", "大钟")
		t.eq(r.hourglass_station_node, -1, "大钟不设校时台")
		return
	t.eq(n.content.enemy, "pendulum_foreman", "监工")
	t.check(not n.content.get("pendulum_reverse", false), "开场未校时")
	if mode == "fresh":
		return
	var before := Q._read(t, r, n)
	print("Q115 ", mode, " ", before)
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助配装")
	var reverse := mode in ["reverse", "leave"]
	var station := r.hourglass_station_node
	print("station ", station, " start ", r.travel.current_id, " time ", r.travel.clock.total)
	t.check(station >= 0 and not f.use_hourglass_station(), "未到站不能校时")
	if station < 0:
		print("station unavailable ", r.hourglass_station_reason)
		return
	if mode == "passing":
		t.check(f.step_to(station, true), "连走经过站点")
		S.settle(f)
		t.check(not r.station_destination and not f.use_hourglass_station(), "经过不能使用")
		return
	if mode == "cancel":
		r.travel.arrival_gate = func(_intent, _first): return true
		t.check(r.step_to(station) and r.travel.is_holding(), "构造猎手拦截")
		t.check(not f.use_hourglass_station(), "挂起不开放")
		t.check(r.travel.cancel_arrival(), "模拟驱逐取消")
		t.check(not r.station_destination and not f.use_hourglass_station(), "取消不能使用")
		return
	if reverse or mode == "control":
		if not S.walk_to(f, station):
			t.check(false, "到站")
			return
		S.settle(f)
		var m = game.base()
		if m.revealing():
			m.finish_reveal()
		if m.rules_open():
			m.close_rules()
		m._view.finish_hop()
		m._view.finish_land()
		m._process(0.1)
		var btn: Button = m._station_button
		print("station route ", r.travel.history, " time ", r.travel.clock.total, " marker ", m._view.hourglass_station)
		if btn == null or not btn.is_visible_in_tree() or btn.disabled:
			t.check(false, "校时入口可用")
			return
		t.check(not n.content.get("pendulum_reverse", false), "经过不自动校时")
		r.events.held_option["test"] = true
		t.check(not f.use_hourglass_station(), "拦截挂起")
		r.events.held_option.erase("test")
		var cost := r.travel.clock.total
		var shown := r.sign_shown
		if reverse:
			btn.pressed.emit()
			t.check(r.hourglass_station_used and not f.use_hourglass_station(), "单次校时")
			t.eq(r.travel.clock.total, cost, "不额外收时")
			t.check(Q._read(t, r, n).contains("开场反摆"), "预告与状态一致")
		t.check(f.save_and_quit() and f.continue_run(), "到站续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(10000)
		t.eq(n.content.get("pendulum_reverse", false), reverse, "读回相位")
		t.eq(r.sign_shown, shown, "线索不重播")
		t.eq(r.hourglass_station_used, reverse, "使用状态")
		t.eq(HourglassStation.can_activate(r), not reverse, "恢复单次权限")
		print("station resume ", r.travel.clock.total, " ", Q._read(t, r, n))
	if mode == "leave":
		t.check(Ref.Trade._exit(f, n.id), "撤离")
		print("leave ", r.travel.history)
		return
	if not Ref.Trip._walk(f,n.id) or f.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "抵达核心")
		return
	print("path ", r.travel.history)
	for item in r.board.items():
		if item.def.id == &"chana" or (mode == "heavy" and item.def.id == &"shortsword"):
			t.check(InventoryService.transfer_auto(r.board,item.uid,r.storage), "收回赶路武器")
	if mode != "fast":
		var blade := ItemInstance.create(f.items.get_def(&"mithril_sword"))
		t.check(r.storage.admit(blade) and r.equip(blade.uid), "重击")
	t.check(f.save_and_quit() and f.continue_run(), "待战续玩")
	r = f.run
	r.player_baseline = CombatantBaseline.with_hp(10000)
	var fights: Array[BattleResult] = []
	r.events.battle_finished.connect(func(_n, result, _won):fights.append(result))
	if not f.start_battle() or fights.is_empty():
		t.check(false, "实战")
		return
	var fight := fights[0]
	var windows := {}
	var heavy := false
	var fast := false
	for ev in fight.log:
		if ev.name != BattleEvent.DAMAGE or ev.side != 1 or not ev.get_bool(&"direct"):
			continue
		var index := floori(float(ev.time) / (4 * U))
		var back := (index % 2 == 0) == reverse
		var expected := (0 if windows.has(index) else 6) if back else -2
		windows[index] = true
		var p := ev.get_int(&"pendulum")
		t.eq(p, expected * U, "实际窗口 %d" % ev.time)
		if ev.get_int(&"amount") > 0:
			heavy = heavy or (ev.get_int(&"raw") == 38 * U and p < 0)
			fast = fast or (ev.get_int(&"raw") == 8 * U and p > 0)
		print("hit ", ev.time, " ", ev.payload)
	if mode == "heavy":
		t.check(heavy, "重击穿挡")
	elif mode == "fast":
		t.check(fast, "抢反摆")
	else:
		t.check(windows.has(0) and windows.has(1) and windows.has(2), "前三段")
	var text := Ref._log(fight)
	t.check(text.contains("正摆") and text.contains("反摆首击"), "战记")
	var screen = game.overlay()
	screen._end_intro()
	if reverse:
		for i in 5000:
			if screen.verdict_shown():
				break
			screen.view()._process(0.1)
	else:
		screen.view().skip_to_end()
	t.check(screen.verdict_shown() and Ref._log(fight) == text, "播放后战记一致")
	var replay := BattleView.new()
	game.add_child(replay)
	var saved := BattleResult.from_dict(fight.to_dict(),fight.buffs)
	replay.play(saved)
	replay.skip_to_end()
	t.check(replay.ended_by_jump and Ref._log(saved) == text, "同场读回跳过")
	replay.free()
	print("outcome ", fight.winner, " ", fight.duration)
	screen.proceed()
	S.settle(f)
	if f.result == null:
		t.check(false, "局终")
		return
	f.finish_result()
	t.eq(f.meta.core_clears.count(&"clockwork_hourglass"), 1, "不重发首胜")
	print("camp ", f.meta.funds, " ", f.meta.core_clears)
