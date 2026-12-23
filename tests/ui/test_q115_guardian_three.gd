extends RefCounted

const Ref := preload("res://tests/ui/test_q30_ruins.gd")
const S := Ref.S
const Q := Ref.Q
const U := StatMath.ONE

static func frame_guard(t: TestCase, root: Window) -> void:
	t.begin("Q115 正式准备页与三路对照")
	var hits := []
	for mode in ["rush","defend","unlatch"]:
		var game = Ref.Setup._game(root, "q115alt")
		hits.append(_trip(t, game, mode))
		game.free()
		S.cleanup("q115alt")
	t.check(hits[2] > hits[1], "卸扣增加6至10秒实扣")

static func _trip(t: TestCase, game, mode: String) -> int:
	var f: GameFlow = game.flow
	preload("res://tests/run/p04_formal.gd").hold_later(f.items)     # 固定种子：后来才进随机池的道具和敌人先拿掉
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(f.enemies)
	f.meta.core_clears.append(&"free_mode")
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(6)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false,"出发")
		return -1
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	preload("res://tests/ui/test_q31_core_signs.gd")._notice(t,game,1)
	var n := Q._core(r)
	t.eq(n.content.enemy,"core_guardian","实际守卫")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	var weapon := &"chana" if mode=="rush" else &"bone_great_axe"
	var inst := ItemInstance.create(f.items.get_def(weapon))
	t.check(r.storage.admit(inst) and r.equip(inst.uid),"辅助装备")
	var id := r.guardian_rack_node
	print("RACK ",id," reason=",r.guardian_rack_reason," start=",r.travel.current_id," core=",n.id)
	if id >= 0:
		print("SITE ",r.map.get_node(id).layout," zone=",r.map.get_node(id).zone," routes=",r.map.routes)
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
		print("HERE ",r.travel.history," clock=",r.travel.clock.total," sign=",r.sign_shown," intel=",r.intel_seen," dest=",r.rack_destination," marker=",m._view.guardian_rack)
		t.check(not r.guardian_rack_used,"没有自动生效")
		if mode=="unlatch":
			var btn: Button = m._rack_button
			if btn==null or not btn.is_visible_in_tree() or btn.disabled:
				t.check(false,"卸扣按钮")
				return -1
			btn.pressed.emit()
			t.check(r.guardian_rack_used and not f.use_guardian_rack(),"仅一次")
		t.check(f.save_and_quit() and f.continue_run(),"存退续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(10000)
		t.eq(r.guardian_rack_used, mode=="unlatch","复原")
	if not Ref.Trip._walk(f,n.id) or f.screen!=GameFlow.Screen.PREBATTLE:
		t.check(false,"到达核心")
		return -1
	print("KIT ",n.content.get("items", []))
	print("PATH ", mode," ",r.travel.history," clock=",r.travel.clock.total," ",Q._read(t,r,n))
	var battles: Array[BattleResult] = []
	r.events.battle_finished.connect(func(_n, result, _won): battles.append(result))
	if not f.start_battle() or battles.is_empty():
		t.check(false,"开战")
		return -1
	var hp := 0
	var returns := []
	for ev in battles[0].log:
		if ev.side!=1:
			continue
		if ev.name==BattleEvent.DAMAGE:
			if ev.time == 6 * U and mode == "defend":
				t.eq(returns, [6 * U], "同刻先补甲再命中")
			print("HIT ",ev.time," absorbed=",ev.get_int(&"absorbed")," block=",ev.get_int(&"block")," amount=",ev.get_int(&"amount"))
			if ev.time>=6*U and ev.time<10*U:
				hp+=ev.get_int(&"amount")
		if ev.name==BattleEvent.RESOURCE_CHANGED and ev.get_name(&"reason")==&"guardian_reserve":
			returns.append(ev.time)
			print("REFILL ",ev.time," ",ev.payload)
	t.eq(returns, [] if mode=="rush" else [10*U if mode=="unlatch" else 6*U],"补甲时刻")
	var screen = game.overlay()
	screen._end_intro()
	screen.view().skip_to_end()
	screen.proceed()
	S.settle(f)
	t.check(f.result!=null,"局终")
	if f.result!=null:
		print("END ",mode," ",hp," ",f.result.outcome)
		f.finish_result()
	return hp
