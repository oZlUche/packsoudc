extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Trip := preload("res://tests/ui/test_q31_journal.gd")
const Trade := preload("res://tests/run/test_q39_caravan.gd")
const Signs := preload("res://ui/game/core_signs.gd")


static func frame_signs(t: TestCase, root: Window) -> void:
	t.begin("Q31 从入图迹象到沿途对策")
	var old := UiText.lang
	for chapter in [&"free_mode",&"clockwork_hourglass"]:
		for value in [2,5]:
			var trip_game = Setup._game(root,"sign32")
			_trip(t,trip_game,chapter,value,false)
			trip_game.free()
			S.cleanup("sign32")
	var game = Setup._game(root,"sign32")
	_trip(t,game,&"clockwork_hourglass",2,true)
	game.free()
	S.cleanup("sign32")
	UiText.lang = old


static func _notice(t: TestCase, game, stage: int) -> void:
	var m = game.base()
	var r: RunState = game.flow.run
	if m.revealing():
		m.finish_reveal()
	if m.rules_open():
		m.close_rules()
	S.skip_opening_pick(m,r)
	m._view.finish_hop()
	m._view.finish_land()
	var layer: NoticeLayer = m.notice_layer()
	layer.clear()
	layer.step(10)
	var before := [r.rng.to_dict().duplicate(true),ItemInstance._next_uid,r.intel_seen.duplicate(),r.travel.clock.total,JSON.stringify(r.map.to_dict())]
	layer.push("priority",true)
	m._process(0.1)
	t.check(r.sign_shown < stage,"警报优先")
	layer.clear()
	layer.step(10)
	m._process(0.1)
	var n := Q._core(r)
	var text := Signs.message(r,n,stage)
	print("sign ",UiText.lang," ",r.sign_enemy," ",r.travel.history," done=",r.sign_done," stage=",r.sign_shown," lines=",layer.lines()," ready=",m._map_available()," coach=",m._coach!=null)
	t.check(text!="" and text in layer.lines() and r.sign_shown==stage,"正常地图告示")
	for scroll in layer.scrolls():
		t.check(scroll.is_visible_in_tree() and scroll.mouse_filter==Control.MOUSE_FILTER_IGNORE,"告示可见且穿透")
	t.check(Q._read(t,r,n).contains(text),"浮窗回看")
	t.eq([r.rng.to_dict(),ItemInstance._next_uid,r.intel_seen,r.travel.clock.total,JSON.stringify(r.map.to_dict())]==before,true,"随机、编号、侦察、时间、节点与物资不变")
	layer.clear()
	UiText.lang = UiText.next_lang(UiText.lang)
	m._process(0.1)
	t.check(layer.lines().is_empty(),"语言切换不重复")
	UiText.lang = UiText.next_lang(UiText.lang)


static func _trip(t: TestCase, game, chapter: StringName, value: int, bypass: bool) -> void:
	var f: GameFlow = game.flow
	var s = game.base()
	f.meta.core_clears.append(chapter)
	if not bypass and chapter == &"free_mode":
		var previous := "grand_magus" if value == 2 else "core_guardian"
		f.meta.core_journal = CoreEncounter.merge({}, {"chapter":String(chapter),"enemy":previous})
	for i in s._chapters.size():
		if s._chapters[i].id == chapter:
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(value)
	s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false,"准备页")
		return
	UiText.lang = "en" if value==5 else "zh"
	var r := f.run
	var n := Q._core(r)
	_notice(t,game,1)
	var id := r.sign_enemy
	if value==2 and not bypass:
		var saved := r.to_dict()
		var copy := RunState.from_dict(saved,r.chapter,r.items,r.enemies,r.sets)
		var travel := copy.travel
		var spawn := travel.current_id
		var next := travel.available_moves()[0]
		travel.arrival_gate = func(_intent,_first): return true
		t.check(travel.step_to(next) and travel.cancel_arrival(),"驱逐取消进点")
		travel.arrival_gate = func(_intent,_first): return false
		t.check(travel.apply(MoveIntent.teleport(next,spawn,1)),"折返")
		travel.wait(1)
		copy.settle_sign_arrival()
		t.eq(copy.sign_done,-1,"折返等待不升级")
		t.check(travel.apply(MoveIntent.teleport(spawn,n.id,1)),"直达核心")
		copy.settle_sign_arrival()
		t.eq(copy.sign_done,-1,"直达不强插")
		saved.erase("core_sign")
		var legacy := RunState.from_dict(saved,r.chapter,r.items,r.enemies,r.sets)
		t.eq(Signs.stage(legacy,Q._core(legacy)),0,"旧局不追认")
		var difficulty := r.difficulty
		for d in [Q.Fog._eleven(),Q.Guard._twelve()]:
			r.difficulty=d
			t.eq(Signs.stage(r,n),0,"侦察限制")
		r.difficulty=difficulty
		r.sign_enemy="wrong"
		t.eq(Signs.stage(r,n),0,"身份冲突")
		r.sign_enemy=id
		r._sign_arrival=n.id
		r.events.battle_retreated.emit(n)
		t.eq(r._sign_arrival,-1,"取消不升级")
		t.eq(Signs.pending(r,n),0,"尚未结算沿途节点")
	t.eq(id,String(n.content.enemy),"身份")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	var item := ItemInstance.create(f.items.get_def(&"chana"))
	t.check(r.storage.admit(item) and r.equip(item.uid),"提示后装备")
	if bypass:
		t.check(Trade._exit(f,n.id) and f.meta.core_journal.is_empty(),"撤离无见闻")
		t.check(f.result!=null and f.result.is_extracted() and f.meta.board.items().any(func(v):return v.def.id==&"chana"),"带刹那撤离")
		print("bypass ",r.travel.history," result=",f.result!=null)
		return
	var first := (11 if value==2 else 8) if chapter==&"free_mode" else 7
	t.check(f.step_to(first),"第一步")
	S.settle(f)
	print("first ",first," ",r.current_node().type," visited=",r.current_node().is_visited()," pending=",r._sign_arrival," entries=",r.map.entry_ids)
	if not r.current_node().is_visited():
		t.eq(Signs.pending(r,n),0,"未结清不推进")
		t.check(f.step_to(10),"沿途第二点")
		S.settle(f)
	_notice(t,game,2)
	if value==2:
		t.check(f.save_and_quit() and f.continue_run(),"途中续玩")
		r=f.run
		n=Q._core(r)
		r.player_baseline=CombatantBaseline.with_hp(10000)
		t.eq(Signs.pending(r,n),0,"读档不重播")
	if not Trip._walk(f,n.id) or f.screen!=GameFlow.Screen.PREBATTLE:
		t.check(false,"到核心")
		return
	var fights: Array[BattleResult]=[]
	r.events.battle_finished.connect(func(_n,result,_w): fights.append(result))
	if not f.start_battle() or fights.is_empty():
		t.check(false,"开战")
		return
	var spec: CombatantSpec = r.events.last_battle.enemy
	var fact := 0
	var swing := 0
	for ev in fights[0].log:
		if ev.name==BattleEvent.DAMAGE and ev.side==1:
			fact=maxi(fact,ev.get_int(&"block"))
			swing=mini(swing,ev.get_int(&"pendulum"))
	var advice := Signs.message(r,n,2)
	match id:
		"core_guardian": t.check(fact>0 and advice.contains(str(StatMath.to_float(fact))),"格挡对应")
		"grand_magus": t.check(advice.contains(DamageTypes.name_of(RuinsCore.crystals(spec,r.items)[0].type)),"实装首发对应")
		"great_clock": t.check(spec.immune_buffs.has(&"poison") and spec.immune_buffs.has(&"bleed"),"双免疫")
		"pendulum_foreman": t.eq(swing,-spec.pendulum_cut*StatMath.ONE,"实扣前正摆")
	print("battle ",r.travel.history," ",r.events.last_battle.content.enemy," block=",fact," immune=",spec.immune_buffs," cut=",spec.pendulum_cut," crystals=",RuinsCore.crystals(spec,r.items)," winner=",fights[0].winner)
	t.eq(String(r.events.last_battle.content.enemy),id,"实战一致")
	var screen=game.overlay()
	screen._end_intro()
	screen.view().skip_to_end()
	screen.proceed()
	S.settle(f)
	t.check(f.result!=null and f.meta.core_journal.get(chapter,{}).has(id),"结算见闻")
