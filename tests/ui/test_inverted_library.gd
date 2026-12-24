extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const View := preload("res://ui/game/inverted_library_view.gd")


static func frame_library(t: TestCase, root: Window) -> void:
	t.begin("Q84 正式准备页 → 书库 → 回营")
	for mode in ["left", "right", "skip", "loss", "discard"]:
		var game = Setup._game(root, "q84")
		_trip(t, game, mode)
		game.free()
		S.cleanup("q84")


static func _start(t: TestCase, game, value: int) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s._chapters[i] = preload("res://tests/run/p04_formal.gd").route_chapter(s._chapters[i])     # 路线与耗时写死了：后加的事件先不算
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	t.check(S.depart(s),"出发")
	var r: RunState = game.flow.run
	S.skip_opening_pick(game.base(), r)
	print("Q84 seed=",value," spawn=",r.travel.current_id," ",r.library)
	return r


static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	var r := _start(t, game, 1)
	t.eq(r.library.nodes, [7,4,6,14,5], "自然命中")
	var path := [1,7,1,2,3,4,3,2,1,7,15,6,5,4,3,11]
	if mode == "discard":
		path = [1,7,1,2,3,4,5,6,14,6,5,4,3,11]
	if mode == "right":
		path[11] = 14
	if mode == "skip":
		path = [3,11]
	if mode == "loss":
		path = [3,4,3,2,1,7,1,2,3,4,12]
	var taken := 0
	print("Q84 ",mode)
	for id in path:
		var n := r.map.get_node(id)
		var before := r.travel.clock.total
		var fee := r.travel.cost_of(MapNavigator.resolve_step(r.map,r.travel.current_id,id))
		game.base()._update_tooltip(id)
		var label := View.label(game.base()._view.library,id)
		if label != "":
			print("tag ",label," hover ",game.base().tooltip_text().right(72))
			t.check("✦" in game.base().tooltip_text(),"浮窗")
		if id == 12:
			r.vitality.current = 1
			r.player_baseline = CombatantBaseline.with_hp(1)
		if not f.step_to(id):
			t.check(false,"移动 %s" % id)
			return
		t.eq(r.travel.clock.total,before + fee,"移动费用")
		if id == 11:
			print("exit ",id," AP ",before,"+",fee,"→",r.travel.clock.total)
			t.check(f.extract(),"撤离")
			break
		if id == 6 and mode == "left":
			t.check(not f.meta.library_learned and f.save_and_quit() and f.continue_run(),"拾取前存退")
			r = f.run
			t.eq(r.library.get("stage"),2,"仍待原事件")
			t.eq(r.library_destination,6,"待结清")
		var screens := []
		for i in 18:
			if not GameFlow.is_overlay(f.screen):
				break
			screens.append(GameFlow.Screen.keys()[f.screen])
			if f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null and id in [1,3,4,5,6,7,15]:
				f.choose_event(2 if id == 3 else 1)
			elif f.screen == GameFlow.Screen.LOOT and r.library.stage == 4:
				taken += 1
				var item: ItemInstance = r.pending_loot.items()[0]
				print("reward ",item.def.id," ",item.uid)
				t.eq(String(item.def.id),r.library.items[r.library.side],"锁定实物")
				if mode == "discard":
					for attempt in 100:
						if not r.board.try_add(ItemInstance.create(item.def, 0), true):
							break
					t.check(not r.board.can_admit(item.def),"同物放不下")
					f.discard_loot()
				else:
					t.eq(f.take_all_loot(),1,"实际拾取")
					t.check(r.board.get_item(item.uid) != null,"棋盘占格")
					if mode == "left":
						t.check(f.save_and_quit() and f.continue_run(),"拾取后存退")
						r = f.run
						t.check(r.library.get("stage") == 4 and r.pending_loot == null,"读回不再发")
			else:
				S.settle_one(f)
		print(id," ",n.type," ",screens," AP ",before,"+",fee,"→",r.travel.clock.total," stage ",r.library.stage)
		if r.is_over():
			break
	print("end ",r.phase," stage ",r.library.stage)
	if mode == "loss":
		t.eq(r.phase,RunState.Phase.DEFEATED,"实战体力耗尽")
	t.eq(taken,0 if mode in ["skip","loss"] else 1,"唯一奖励")
	t.check(r.is_over(),"局终")
	if not r.is_over():
		return
	f.finish_result()
	var saved := MetaSave.read(f.items, f.meta_path)
	t.check(saved.core_journal.is_empty(),"无核心见闻误记")
	t.eq(saved.library_learned,mode != "skip","知识")
	if mode in ["left","right"]:
		var cargo := (saved.board.items()+saved.warehouse.items()).map(func(x):return String(x.def.id))
		print("cargo ",cargo)
		t.check(r.library.items[r.library.side] in cargo,"带出")
	if mode == "left":
		var camp = game.base()
		camp.open_shelf("codex")
		camp._codex_filter_btns.cores.pressed.emit()
		t.check(camp._journal_page.visible and camp._journal_page.find_child("LibraryKnowledge",true,false) != null,"图鉴")
		f.new_run()
		var next := _start(t, game, 2)
		t.eq(next.library.stage,1,"直接识路")
		t.check(next.library.nodes != r.library.nodes,"重新选址")


static func frame_edges(t: TestCase, root: Window) -> void:
	t.begin("Q84 商队、灾变与异常回退")
	RoadWagon.allowed = false     # EXTRACT-01：有货车的局没有商队，这几个种子验的是商队
	for value in [1,6,17]:
		var game = Setup._game(root, "q84edge")
		var r := _start(t,game,value)
		var eve := false
		for n: MapNode in r.map.nodes.values():
			eve = eve or n.content.has("eve")
		var trade = preload("res://tests/run/test_q39_caravan.gd")._stop(r)
		print("eve=",eve," caravan=",trade != null)
		t.eq(eve,value == 17,"灾变优先")
		t.eq(trade != null,value == 6,"商队保留")
		if value != 1:
			t.check(r.library.is_empty() and View.label(r.library,4) == "","未投放无标记")
		else:
			_edges(t,r)
		game.free()
		S.cleanup("q84edge")
	RoadWagon.allowed = true


static func _edges(t: TestCase, r: RunState) -> void:
	var old := r.to_dict()
	old.erase("library")
	var copy := RunState.from_dict(old,r.chapter,r.items,r.enemies,r.sets)
	t.check(copy.library.is_empty(),"旧档不补抽")
	copy.dispose()
	for row in [["items",["antler","missing"]],["nodes",[1,2,3,4,5]],["nodes",[7,4,6,6,5]],["stage",99],["side",true]]:
		var raw := r.library.duplicate(true)
		raw[row[0]] = row[1]
		t.check(InvertedLibrary.read(r,raw).is_empty(),"坏档拒绝")
	var before := r.map.to_dict().duplicate(true)
	var global_seed := r.run_seed
	CaravanStop.register(r)
	var stop = preload("res://tests/run/test_q39_caravan.gd")._stop(r)
	var original: Dictionary = stop.content.duplicate(true)
	var drop := _sample(r)
	var again := InvertedLibrary.offer(r,false)
	t.eq(_sample(r),drop,"原搜索流和掉落一致")
	print("ordinary search ",drop)
	t.eq(again,r.library,"选址可重现")
	t.check(before == r.map.to_dict() and global_seed == r.run_seed,"地图和内容种子未变")
	stop.content = original
	var limited := r.map.to_dict().duplicate(true)
	for n: MapNode in r.map.nodes.values():
		if n.type == &"extract":
			n.content.fee = 10
	t.check(InvertedLibrary.offer(r,false).is_empty() and stop.content == original,"无免费出口保留商队")
	print("map=",JSON.stringify(limited).sha256_text()," seed=",global_seed)
	r.travel.arrival_gate = func(_move,_first):return true
	r.library.nodes[0] = 3
	t.check(r.step_to(3) and r.has_pending_arrival() and not r.finish_library_visit(),"挂起不结清")
	t.check(r.travel.cancel_arrival() and r.library_destination == -1 and r.library.stage == 0,"取消不结清")
	r.travel.arrival_gate = Callable()
	r.map.get_node(4).state = MapNode.State.VISITED
	r.library.stage = 1
	t.check(r.step_to(4,true) and not r.finish_library_visit() and r.library.stage == 1,"连走经过")


static func _sample(r: RunState) -> Array:
	var node := MapNode.from_dict(r.map.get_node(6).to_dict().duplicate(true))
	var rng := r.events._rng_for(node,"search")
	var session := SearchSession.new(node,r.events.rules.search,r.items,rng,r.events._depth_of(node))
	session.search()
	return [session.found, rng.state]
