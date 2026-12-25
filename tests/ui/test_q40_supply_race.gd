extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")

static func _start(t: TestCase, game, value: int,difficulty := 3) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(difficulty)
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	t.check(S.depart(s),"出发")
	var r: RunState = game.flow.run
	S.skip_opening_pick(game.base(), r)
	print("Q40 seed=",value," spawn=",r.travel.current_id," ",r.race)
	return r

static func frame_race(t: TestCase, root: Window) -> void:
	t.begin("Q40 进阶三")
	for level in [0,3]:
		var control = Setup._game(root,"q40")
		var normal := _start(t,control,1,level)
		t.check(normal.race.is_empty() and (normal.hunters != null)==(level==3),"保留原局")
		control.free()
		S.cleanup("q40")
	for mode in ["first","catch","skip","discard","tie","expel"]:
		var game = Setup._game(root,"q40")
		_trip(t,game,mode)
		game.free()
		S.cleanup("q40")


## 背包装不下这件时，从后往前丢掉路上捡的东西，直到放得下；包和辅助武器不动
static func _make_room(r: RunState, def: ItemDef) -> void:
	var picked := r.board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and not i.def.id in [&"chana", &"shortsword"])
	while not r.board.can_admit(def) and not picked.is_empty():
		r.board.remove((picked.pop_back() as ItemInstance).uid)


static func _trip(t: TestCase,game,mode: String) -> void:
	var f: GameFlow = game.flow
	var r := _start(t,game,4)
	t.eq(r.race.get("target"),15,"自然命中")
	if r.race.is_empty():
		return
	if mode == "first":
		_edges(t,r)
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助装备")
	var path := [2,1,8,15,14,20]
	if mode == "catch":
		path = [2,3,2,3,2,3,2,1,8,15,14,20]
	if mode == "skip":
		path = [12,13,20]
	print("mode ",mode)
	var view := preload("res://ui/game/supply_race_view.gd")
	game.base()._update_tooltip(15)
	print("tag ",view.label(r,15,true)," hover ",game.base().tooltip_text().right(90))
	t.check("物资" in game.base().tooltip_text(),"地图预告")
	var count := 0
	var filler := 0
	for id in path:
		var n := r.map.get_node(id)
		if id == 15 and mode in ["tie","expel"]:
			var cost := r.travel.cost_of(MapNavigator.resolve_step(r.map,8,15))
			r.travel.clock.spend(9-r.hunters.step_count()-cost)
		if not f.step_to(id):
			print("blocked ",r.travel.current_id," ",r.phase," ",MapNavigator.available_moves(r.map,r.travel.current_id)," ",r.events.pending_battle)
			t.check(false,"移动 %s" % id)
			return
		if id == 15 and mode in ["tie","expel"]:
			print("tie ",r.hunters.step_count()," held ",r.race.held," arrival ",r.has_pending_arrival())
			t.check(r.race.held and r.has_pending_arrival() and r.race.owner=="ground","同刻玩家优先")
			if mode == "expel":
				r.hunters.expel_player()
				r.hunters.sync_race()
				t.check(r.travel.current_id==8 and r.race.owner=="carrier" and r.library_destination==-1,"驱逐取消先手")
				return
		if id == 20:
			print("exit ",id," AP ",r.travel.clock.total)
			t.check(f.extract(),"撤离")
			break
		if id == 8 and mode=="catch":
			print("carrier ",view.label(r,15,true))
			t.check("携货猎手" in view.label(r,15,true),"猎手携货可见")
		if id == 8 and mode in ["first","catch"]:
			var owner: String = r.race.owner
			t.check(f.save_and_quit() and f.continue_run(),"抢前或携货存退")
			r = f.run
			print("restore ",r.race)
			t.eq(r.race.get("owner"),owner,"恢复")
			if r.race.is_empty():
				return
		var screens := []
		for i in 20:
			if not GameFlow.is_overlay(f.screen):
				break
			screens.append(GameFlow.Screen.keys()[f.screen])
			if f.screen == GameFlow.Screen.LOOT:
				print("box ",r.pending_loot.items().map(func(x):return [x.def.id,x.uid]))
				var rewards := r.pending_loot.items().filter(func(x):return x.def.id == &"antler")
				if not rewards.is_empty():
					count += rewards.size()
					var uid: int = rewards[0].uid
					if mode == "discard":
						for attempt in 100:
							if not r.board.try_add(ItemInstance.create(rewards[0].def,0),true):
								break
							filler += 1
						t.check(not r.board.can_admit(rewards[0].def),"满包")
						f.discard_loot()
						t.check(r.board.get_item(uid)==null,"放弃")
					else:
						_make_room(r, rewards[0].def)     # 【构造】路上捡的随种子变，可能先把包塞满了
						f.take_all_loot()
						t.check(r.board.get_item(uid)!=null,"奖励占格")
						t.check(f.save_and_quit() and f.continue_run(),"取货后存退")
						r = f.run
						t.check(r.race.get("owner")=="player" and r.pending_loot==null,"不重发")
					continue
			if id == 12 and f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null and r.events.pending_event().options.size()>1:
				f.choose_event(1)
			elif f.screen == GameFlow.Screen.CHEST:
				f.leave_chest()
			else:
				S.settle_one(f)
		print(id," ",n.type," ",screens," AP ",r.travel.clock.total," ",r.race.get("phase")," ",r.race.get("owner")," ",r.race.get("pos")," next ",r.race.get("next"))
		if r.is_over():
			break
	t.eq(count,0 if mode=="skip" else 1,"仅一次")
	t.check(r.is_over(),"局终")
	if r.is_over():
		f.finish_result()
		var saved := MetaSave.read(f.items, f.meta_path)
		var cargo := (saved.board.items()+saved.warehouse.items()).map(func(x):return String(x.def.id))
		print("cargo ",cargo)
		if mode=="discard":
			t.eq(cargo.count("antler"),filler,"仅辅助填充物回营")
		else:
			t.eq(cargo.count("antler"),0 if mode=="skip" else 1,"带回")


static func _edges(t: TestCase,r: RunState) -> void:
	var s := r.race.duplicate(true)
	SupplyRace.advance(s,8,true)
	t.check(s.held and s.owner=="ground" and s.pos==1,"同刻挂起")
	SupplyRace.advance(s,8,true)
	t.check(s.held and SupplyRace.claim(s) and not SupplyRace.claim(s),"免费步与先手")
	SupplyRace.advance(s,20,false)
	t.check(s.phase=="gone" and s.owner=="player","空手离图")
	s = r.race.duplicate(true)
	SupplyRace.advance(s,8,true)
	SupplyRace.advance(s,8,false)
	t.check(s.owner=="carrier" and not SupplyRace.claim(s),"取消后地面无货")
	SupplyRace.advance(s,16,false)
	t.check(s.owner=="lost" and not SupplyRace.defeat(s),"离图不重发")
	s = r.race.duplicate(true)
	SupplyRace.advance(s,12,false)
	t.check(SupplyRace.location(s)==14 and SupplyRace.defeat(s) and not SupplyRace.defeat(s),"跨步截获")
	var original := r.race.duplicate(true)
	var h := Hunter.new()
	h.node_id = 7
	SupplyRace.after_loss(r,h,true,2)
	t.check(r.race.phase=="escape" and r.race.owner=="ground" and r.race.next==6,"半血空手退")
	r.race = original
	var d := r.to_dict()
	for key in ["owner","uid","pos","next","route","target"]:
		var bad := d.duplicate(true)
		bad.supply.erase(key)
		t.check(SupplyRace.read(r,bad).is_empty(),"坏档 "+key)
