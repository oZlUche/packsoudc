extends RefCounted

const Ref := preload("res://tests/ui/test_q30_ruins.gd")
const S := Ref.S
const Q := Ref.Q
const U := StatMath.ONE

static func frame_mirror(t: TestCase, root: Window) -> void:
	t.begin("Q115 正式准备页与三路对照")
	var hits := []
	for mode in ["rush","defend","unlatch"]:
		var game = Ref.Setup._game(root, "q115alt")
		hits.append(_trip(t, game, mode))
		game.free()
		S.cleanup("q115alt")
	t.check(hits[2] > hits[1], "改接增加镜幕实扣")

static func _trip(t: TestCase, game, mode: String) -> int:
	var f: GameFlow = game.flow
	preload("res://tests/run/p04_formal.gd").hold_later(f.items)     # 固定种子：后来才进随机池的道具先拿掉
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(f.enemies)     # RUINS-BOSS-03
	f.meta.core_clears.append(&"free_mode")
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(5)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false,"出发")
		return -1
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	preload("res://tests/ui/test_q31_core_signs.gd")._notice(t,game,1)
	var n := Q._core(r)
	t.eq(n.content.enemy,"grand_magus","实际导师")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	var weapon := &"chana"
	var inst := ItemInstance.create(f.items.get_def(weapon))
	t.check(r.storage.admit(inst) and r.equip(inst.uid),"辅助装备")
	var id := r.magus_lamp_node
	print("LAMP ",id," reason=",r.magus_lamp_reason," start=",r.travel.current_id," core=",n.id)
	if mode!="rush":
		if id<0 or not S.walk_to(f,id):
			t.check(false,"可到站")
			return -1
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
		print("HERE ",r.travel.history," clock=",r.travel.clock.total," sign=",r.sign_shown," intel=",r.intel_seen," dest=",r.magus_lamp_destination," marker=",m._view.magus_lamp)
		t.check(not r.magus_lamp_used,"没有自动生效")
		if mode=="unlatch":
			var btn: Button = m._magus_lamp_button
			if btn==null or not btn.is_visible_in_tree() or btn.disabled:
				t.check(false,"改接按钮")
				return -1
			btn.pressed.emit()
			t.check(r.magus_lamp_used and not f.use_magus_lamp(),"仅一次")
		t.check(f.save_and_quit() and f.continue_run(),"存退续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(10000)
		t.eq(r.magus_lamp_used, mode=="unlatch","复原")
		t.eq(MagusLamp.can_activate(r),mode=="defend","续玩权限")
		if mode=="unlatch":
			for key in ["seed","station","legacy"]:
				var raw := r.to_dict().duplicate(true)
				match key:
					"seed": raw.core_reward.seed = -1
					"station": raw.magus_lamp[0] = n.id
					"legacy": raw.erase("magus_lamp")
				var invalid := RunState.from_dict(raw,r.chapter,r.items,r.enemies,r.sets)
				t.check(invalid!=null and not invalid.magus_lamp_used and not Q._core(invalid).content.has("lamp_used"),key)
				if invalid!=null:
					invalid.dispose()
	if not Ref.Trip._walk(f,n.id) or f.screen!=GameFlow.Screen.PREBATTLE:
		t.check(false,"到达核心")
		return -1
	for item in r.board.items():
		if item.def.has_tag(&"weapon"):
			t.check(InventoryService.transfer_auto(r.board,item.uid,r.storage),"收回赶路武器")
	var blade := ItemInstance.create(f.items.get_def(&"bone_great_axe" if mode=="rush" else &"longsword"))
	t.check(r.storage.admit(blade) and r.equip(blade.uid),"实战配装")
	var vial := ItemInstance.create(f.items.get_def(&"poison_vial"))     # 持续伤害的来源固定带上，不靠路上捡到
	t.check(r.storage.admit(vial) and r.equip(vial.uid),"毒瓶")
	print("GEAR ",r.board.items().map(func(x):return x.def.id))
	print("PATH ", mode," ",r.travel.history," clock=",r.travel.clock.total," ",Q._read(t,r,n))
	var battles: Array[BattleResult] = []
	r.events.battle_finished.connect(func(_n, result, _won): battles.append(result))
	if not f.start_battle() or battles.is_empty():
		t.check(false,"开战")
		return -1

	var fight := battles[0]
	var hp := 0
	var durations := []
	var opened := -1
	var dot := 0
	for ev in fight.log:
		if ev.get_name(&"effect")==MagusMirror.EFFECT:
			print("M ",ev.time," ",ev.payload)
			if ev.get_name(&"phase")==&"open":
				durations.append(ev.get_int(&"due")-ev.time)
				if opened < 0:
					opened = ev.time
		if ev.name==BattleEvent.DAMAGE and ev.side==1 and ev.get_bool(&"direct"):
			@warning_ignore("integer_division")
			if opened >= 0 and ev.time >= opened + U/2 and ev.time < opened + 2*U:
				hp += ev.get_int(&"amount")
				print("comparison ",ev.time," ",hp)
		if ev.name==BattleEvent.DAMAGE and ev.side==1 and ev.get_int(&"route")==DamagePacket.Route.DOT and opened>=0:
			dot += ev.get_int(&"amount")
	@warning_ignore("integer_division")
	t.eq(durations,[2*U] if mode=="rush" else [U/2 if mode=="unlatch" else 2*U,2*U],"开幕时长")
	print("DOT ",dot)
	if mode!="rush":
		t.check(dot>0 and hp>0,"持续伤害和对照命中")
	t.eq(fight.winner,0,"胜利")
	var log_ref = preload("res://tests/ui/test_q30_hourglass.gd")
	var original: String = log_ref._log(fight)
	print("WIN ",fight.winner," ",fight.duration)
	var screen = game.overlay()
	screen._end_intro()
	screen.view().skip_to_end()
	for i in 2:
		var replay := BattleView.new()
		game.add_child(replay)
		var saved := BattleResult.from_dict(fight.to_dict(),fight.buffs)
		replay.play(saved)
		replay.skip_to_end()
		t.check(replay.ended_by_jump and log_ref._log(saved)==original and saved.winner==fight.winner,"重复回放")
		replay.free()
	screen.proceed()
	S.settle(f)
	t.check(f.result!=null,"局终")
	if f.result!=null:
		print("END ",mode," ",hp," ",f.result.outcome)
		t.eq(String(f.result.outcome),"extracted","回营")
		f.finish_result()
	return hp
