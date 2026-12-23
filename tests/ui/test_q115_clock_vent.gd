extends RefCounted

const Ref := preload("res://tests/ui/test_q30_hourglass.gd")
const S := Ref.S
const Q := Ref.Q
const U := StatMath.ONE

static func frame_station(t: TestCase, root: Window) -> void:
	t.begin("Q115 · 正式准备、地图、续玩与回营")
	for mode in ["first", "fast", "control", "reverse", "leave", "passing", "cancel", "clock"]:
		var game = Ref.Setup._game(root, "q115")
		_trip(t, game, mode)
		game.free()
		S.cleanup("q115")

static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	if mode != "first":
		f.meta.core_clears.append(&"clockwork_hourglass")
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"clockwork_hourglass":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(11 if mode == "clock" else 5)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false, "出发")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var n := Q._core(r)
	print("route ",mode," ",r.difficulty.level," ",n.content.enemy," ",r.clock_vent_node," ",r.clock_vent_reason," ",n.content.get("clock_vent_active"))
	t.eq(n.content.enemy, "great_clock", "大钟")
	if mode == "first":
		t.check(r.clock_vent_node == -1 and not n.content.has("clock_vent_active"), "首次不启用")
		return
	if mode == "clock":
		t.eq(EnemyKit.spec_of(n.content,r.enemies,r.pool,r.items,true).clock_vent_valves.size(),2,"种子11双阀")
		return
	print("graph ",r.map.entry_ids," ",ClockVentStation._generated_route_to_core(r,r.travel.current_id,n.id))
	var before := Q._read(t, r, n)
	t.check(not before.contains("暂存"), "未公开不透露阀门")
	print("Q115 ", mode, " ", before)
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助配装")
	var reverse := mode in ["reverse", "leave"]
	var station := r.clock_vent_node
	print("station ", station, " start ", r.travel.current_id, " time ", r.travel.clock.total)
	t.check(station >= 0 and not f.use_clock_vent_station(), "未到站不能排汽")
	if station < 0:
		print("station unavailable ", r.clock_vent_reason)
		return
	if mode == "passing":
		t.check(f.step_to(station, true), "连走经过站点")
		S.settle(f)
		t.check(not r.clock_vent_destination and not f.use_clock_vent_station(), "经过不能使用")
		return
	if mode == "cancel":
		r.travel.arrival_gate = func(_intent, _first): return true
		t.check(r.step_to(station) and r.travel.is_holding(), "构造猎手拦截")
		t.check(not f.use_clock_vent_station(), "挂起不开放")
		t.check(r.travel.cancel_arrival(), "模拟驱逐取消")
		t.check(not r.clock_vent_destination and not f.use_clock_vent_station(), "取消不能使用")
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
		S.skip_opening_pick(m,r)
		m.notice_layer().clear()
		m.notice_layer().step(10)
		m._process(0.1)
		var btn: Button = m._clock_vent_button
		print("station route ", r.travel.history, " time ", r.travel.clock.total, " sign ",r.sign_shown," marker ", m._view.clock_vent_station)
		if btn == null or not btn.is_visible_in_tree() or btn.disabled:
			t.check(false, "排汽入口可用")
			return
		t.check(not n.content.get("clock_vent_vented", false), "经过不自动排汽")
		r.events.held_option["test"] = true
		t.check(not f.use_clock_vent_station(), "拦截挂起")
		r.events.held_option.erase("test")
		var cost := r.travel.clock.total
		var shown := r.sign_shown
		if reverse:
			btn.pressed.emit()
			t.check(r.clock_vent_used and not f.use_clock_vent_station(), "单次排汽")
			t.eq(r.travel.clock.total, cost, "不额外收时")
			t.check(Q._read(t, r, n).contains("已排汽"), "预告与状态一致")
		t.check(f.save_and_quit() and f.continue_run(), "到站续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(10000)
		t.eq(n.content.get("clock_vent_vented", false), reverse, "读回排汽状态")
		t.eq(r.sign_shown, shown, "线索不重播")
		t.eq(r.clock_vent_used, reverse, "使用状态")
		t.eq(ClockVentStation.can_activate(r), not reverse, "恢复单次权限")
		if reverse:
			var raw := r.to_dict().duplicate(true)
			raw.core_reward.seed = -1
			var invalid := RunState.from_dict(raw,r.chapter,r.items,r.enemies,r.sets)
			t.check(invalid != null and not invalid.clock_vent_used and not Q._core(invalid).content.has("clock_vent_vented"), "异局记录不享受排汽")
			if invalid != null:
				invalid.dispose()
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
		if item.def.id in [&"chana", &"shortsword"] and mode != "fast":
			t.check(InventoryService.transfer_auto(r.board,item.uid,r.storage), "收回赶路武器")
	if mode != "fast":
		var armor := ItemInstance.create(f.items.get_def(&"steel_round_shield"))
		t.check(r.storage.admit(armor) and r.equip(armor.uid), "钢圆盾")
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
	var spec: CombatantSpec = r.events.last_battle.enemy
	print("vents ",spec.clock_vent_valves, " ",spec.clock_vent_vented)
	t.eq(spec.clock_vent_valves.size(),2,"两只阀门")
	t.eq(spec.clock_vent_vented,reverse,"本场排汽")
	var stored := []
	var applied := []
	var ticks := []
	var pierced := false
	for e in fight.log:
		if e.get_name(&"effect") == &"clock_vent":
			stored.append([e.time,e.get_int(&"uid"),e.get_int(&"held")])
		if e.name == BattleEvent.STATUS_STACKED and e.get_name(&"buff") == &"scorch":
			applied.append([e.time,e.get_int(&"delta")])
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_name(&"origin") == &"buff:scorch":
			ticks.append([e.time,e.get_int(&"amount")])
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"block") > 0 and e.get_int(&"amount") > 0:
			pierced = true
	print("held ",stored," applied ",applied.slice(0,4)," ticks ",ticks," final ",fight.final.sides[0].resources)
	t.eq(fight.winner,0,"胜利")
	if mode == "fast":
		t.check(stored.size()==2 and applied.is_empty() and ticks.is_empty(),"第三次前获胜")
	elif reverse:
		t.check(stored.is_empty() and applied.slice(0,3)==[[15000,1],[15000,1],[30000,1]],"每次施加")
	else:
		t.check(stored.size()==3 and stored[0][0]==stored[1][0] and stored[0][1]!=stored[1][1],"同刻分计")
		t.check(applied.slice(0,2)==[[30000,3],[30000,1]] and not ticks.is_empty() and pierced,"合并、第四次正常、承受并穿挡")
		_edges(t,r.events.last_battle.player,spec)
	var text := Ref._log(fight)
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


static func _edges(t: TestCase, player: CombatantSpec, enemy: CombatantSpec) -> void:
	var target := CombatantRuntime.from_spec(player,0)
	var owner := CombatantRuntime.from_spec(enemy,1)
	var battle := BattleContext.create(target,owner,RandomNumberGenerator.new())
	var cv := owner.clock_vent
	for rt in owner.rules:
		if cv.sources.get(rt.source_uid) != rt.rule:
			continue
		var ctx := RuleContext.create(battle,owner,rt)
		var buff := (rt.rule.effects[0] as ApplyStatus).buff
		ctx.event = BattleEvent.make(BattleEvent.DAMAGE,0,0,{"source_side":1,"uid":rt.source_uid,"cancelled":true})
		t.check(not ClockVent.intercepts(ctx,target,buff),"取消命中不拦截")
		ctx.event.payload.cancelled = false
		target.immune_buffs.append(buff.id)
		ApplyStatus.give(ctx,target,buff,1)
		target.immune_buffs.erase(buff.id)
		t.eq(cv.requests,0,"免疫不计")
		ApplyStatus.give(ctx,target,buff,3)
		ctx.event.payload.uid = -1
		t.eq(ApplyStatus.give(ctx,target,buff,1),1,"非本阀照常")
		ctx.event.payload.uid = rt.source_uid
		t.eq(ApplyStatus.give(ctx,target,buff,2),1,"溢出")
		t.eq(cv.held,4,"暂存上限")
		t.eq(ApplyStatus.give(ctx,target,buff,1),5,"4+1")
		t.eq(ApplyStatus.give(ctx,target,buff,1),1,"第四次正常")
		return
	t.check(false,"缺原阀门规则")
