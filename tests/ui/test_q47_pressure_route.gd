extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_pressure(t: TestCase, root: Window) -> void:
	t.begin("Q47 同档分路")
	var source: Variant = Setup._game(root,"src47",false)
	var owner: GameFlow = source.flow
	S.pass_tutorials(owner)
	owner.meta.funds = 300
	owner.meta.grant_unlock(&"ascension_3")
	owner.meta.grant_unlock(Pact.UNLOCK)     # 466：铜板
	owner.meta.grant_bags([owner.items.get_def(&"bag_leather"),owner.items.get_def(&"bag_leather")])
	owner.meta.grant([owner.items.get_def(&"chana"),owner.items.get_def(&"shortsword")])
	t.check(owner.save_meta(),"保存")
	var snapshot := FileAccess.get_file_as_string(owner.meta_path)
	source.free()
	S.cleanup("src47")
	var starts := []
	for mode in [0,1]:
		var prefix := "pressure%d" % mode
		S.cleanup(prefix)
		var paths := S.paths(prefix)
		t.eq(AtomicFile.write(paths.meta,snapshot), OK, "复制前态")
		var game: Variant = load("res://ui/game/game.tscn").instantiate()
		game.save_path = paths.run
		game.meta_path = paths.meta
		game.settings_path = paths.settings
		root.add_child(game)
		_play(t,game,mode,starts)
		game.free()
		S.cleanup(prefix)
	t.eq(starts.size(), 2, "两路起点")
	if starts.size() == 2:
		t.eq(starts[0],starts[1],"共同前态与实物")


static func _play(t: TestCase, game: Variant, mode: int, starts: Array) -> void:
	var f: GameFlow = game.flow
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.choose_character(0)
	s.choose_preset(-1)
	s.show_page(1)
	print("rack ",f.meta.rack.items().size()," stash ",f.meta.warehouse.items().size())
	for bag in f.meta.rack.items().duplicate():
		t.check(s.quick_move(s._rack_view, bag.uid),"摆包")
	for it in f.meta.warehouse.items():
		t.check(s.carry_in(it.uid),"携带 " + String(it.def.id))
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false,"出征")
		return
	var r := f.run
	S.skip_opening_pick(game.base(),r)
	var cd := CountdownModule.of(r)
	var gear := r.board.items().map(func(it): return [it.uid,it.def.id])
	print("START ",mode," ",r.difficulty_id," ",r.travel.current_id," ",r.wallet.balance," ",r.vitality.current," gear=",gear)
	t.eq([r.difficulty_id,r.run_seed,r.travel.current_id,r.wallet.balance,f.meta.funds,r.vitality.current],[Pact.ID,2,5,100,200,3],"同档正式出发")
	var losses := []
	r.vitality.changed.connect(func(_now,_cap,delta,reason): losses.append([delta,reason]))
	r.wallet.changed.connect(func(now,delta,reason): print("wallet ",now," ",delta," ",reason))
	var path := []
	for k in 6:
		path.append_array([14,5])
	path.append_array([[14,13,20,19,20,21],[6,7,8,9,8,7,16,22,21]][mode])
	var interceptions := []
	var battles := 0
	for i in path.size():
		var id: int = path[i]
		if r.is_over():
			t.check(false,"提前终局")
			return
		var positions := r.hunters.alive().map(func(h): return h.node_id)
		if i == 12:
			starts.append([gear,positions,r.travel.current_id,r.travel.clock.total,cd.left(),r.wallet.balance,r.vitality.current])
		game.base()._update_tooltip(id)
		var tip: String = game.base().tooltip_text()
		var p := ActionPreview.of(r,[id] as Array[int])
		var loss: int = p[ActionPreview.VITALITY]
		if loss > 0 or id == 19:
			print("tip ",tip.replace("\n"," "))
			t.check(("侵蚀" in tip and "−1" in tip) if loss > 0 else "追猎者" in tip,"预告可见")
		var before := r.vitality.current
		print("step ",id," time=",r.travel.clock.total," left=",cd.left()," hunters=",positions," preview=",loss)
		if not f.step_to(id):
			t.check(false,"移动至 %d" % id)
			return
		t.eq([r.travel.clock.total,cd.left(),before-r.vitality.current],[i+1,35-i,loss],"计时及移动侵蚀")
		for j in 20:
			if not GameFlow.is_overlay(f.screen):
				break
			print("overlay ",GameFlow.Screen.keys()[f.screen]," event=",r.events.pending.get("event",""))
			if f.screen == GameFlow.Screen.EVENT and r.events.pending.has("hunter"):
				interceptions.append(id)
				f.choose_event(0)
			elif id == 21 and f.screen == GameFlow.Screen.EVENT:
				break
			elif f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size()-1)
			else:
				if f.screen == GameFlow.Screen.BATTLE:
					battles += 1
				S.settle_one(f)
	print("finish ",interceptions," battles=",battles," losses=",losses," left=",cd.left()," wallet=",r.wallet.balance)
	t.eq(interceptions,[19] if mode == 0 else [],"拦截地点")
	t.eq(battles,2 if mode == 0 else 0,"战斗次数")
	t.eq(losses,[] if mode == 0 else [[-1,&"erosion"]],"体力变动来源")
	t.eq(r.vitality.current,3-mode,"撤离前体力")
	var cash := r.wallet.balance
	var fee := PaidExtracts.fee_of(r.map.get_node(21))
	t.eq([r.travel.current_id,fee,cash],[21,50,175 if mode == 0 else 100],"出口与实款")
	if not f.extract():
		t.check(false,"撤离")
		return
	var result := f.result
	t.check(result.is_extracted(),"撤离成功")
	t.eq(result.balance,cash-fee,"实付")
	var carried := result.carried.duplicate()
	print("carried ",carried.map(func(it): return [it.uid,it.def.id])," balance=",result.balance)
	game.base().to_step(2)
	var got: Dictionary = game.base().store_all()
	var home := MetaSave.read(f.items,f.meta_path,f.meta_rules,f.tech_defs)
	print("stored ",got," home=",home.funds," warehouse=",home.warehouse.items().map(func(it): return [it.uid,it.def.id]))
	t.eq(home.funds,200+cash-fee,"营地余额")
	print("rack after=",home.rack.items().map(func(it): return [it.uid,it.def.id]))
	t.eq([carried.size(),got.moved,got.left],[8,8,0],"全部带回入库")
	t.eq(carried.map(func(it): return it.def.id),gear.map(func(row): return row[1]),"带出清单")
	var stored := home.warehouse.items() + home.rack.items()
	for it in carried:
		var uid: int = it.uid
		t.eq(stored.filter(func(obj): return obj.uid == uid).size(),1,"编号唯一")
		var saved: ItemInstance = home.rack.get_item(uid) if BagRack.holds(it.def) else home.warehouse.get_item(uid)
		t.check(saved != null and saved.def.id == it.def.id,"读盘有带回物 %d" % it.uid)
