extends RefCounted
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_store(t: TestCase,root: Window) -> void:
	t.begin("Q39 三路准备、实走、带回")
	for mode in 3:
		var game = Setup._game(root,"q39trip")
		_trip(t,game,mode,13)
		game.free()
		S.cleanup("q39trip")


static func _trip(t: TestCase,game,mode: int,value: int) -> void:
	var f: GameFlow = game.flow
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(value)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false,"准备页")
		return
	var r := f.run
	S.skip_opening_pick(game.base(),r)
	var s := r.locked_store
	print("store ",value," ",mode," ",s.get("sites"))
	if s.is_empty():
		t.check(false,"正式站点")
		return
	t.check(game.base()._view.store_labels.has(s.sites[0]) and game.base()._view.store_labels.has(s.sites[1]),"地图显示钥匙和仓")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	var path: Array = s.paths[mode].duplicate()
	var received := -1
	for dest in path.slice(1):
		var start := r.travel.clock.total
		if not f.step_to(dest):
			t.check(false,"移动失败 "+str(dest))
			return
		var arrival := r.travel.clock.total
		for i in 30:
			if f.screen == GameFlow.Screen.LOOT and s.opened and received<0:
				received = s.uid
				print("open ",s.method," ",s.item," uid=",received)
				t.check(f.save_and_quit() and f.continue_run(),"拾取前重读")
				r = f.run
				s = r.locked_store
				if s.is_empty() or r.pending_loot==null or not r.pending_loot.has_item(received):
					t.check(false,"原箱原物")
					return
				t.check(f.take_loot(received) and _equip_making_room(r,received),"取货装包")
			elif dest==path.back() and f.screen==GameFlow.Screen.EVENT:
				print("exit ",r.current_node().type," ",r.travel.current_id," ", CountdownModule.of(r).left()," ",PaidExtracts.closes_at(r.current_node()), " ", r.board.has_item(received))
				t.check(f.extract(),"免费撤离")
				break
			elif GameFlow.is_overlay(f.screen):
				S.settle_one(f)
			else:
				break
		print("move ",dest," cost=",arrival-start," now=",arrival," settled=",r.travel.clock.total)
		if mode==0 and dest==s.sites[0] or mode==1 and dest==s.sites[2] and received<0:
			print("checkpoint ",dest," ",s.stage," key=",s.key_id," at=",s.key_at)
			var shown: Dictionary = game.base()._view.store_labels.duplicate()
			for id: int in shown.keys():
				if PuzzleSpot.on(r.map.get_node(id)):
					shown.erase(id)     # SEARCH-01：枯井这些点自己的字，不归仓库管
			t.eq(shown,LockedStoreView.labels(r),"实走刷新标记")
			t.check(f.save_and_quit() and f.continue_run(),"中途重读")
			r = f.run
			s = r.locked_store
			if s.is_empty():
				t.check(false,"中途状态")
				return
			r.player_baseline = CombatantBaseline.with_hp(10000)
			t.check(s.key_at>=0 if mode==0 else s.stage==2,"钥匙或绕行进度")
	if f.result==null:
		t.check(false,"缺结算")
		return
	var receipt: Dictionary = f.result.destinations.get(received,{})
	# 永久仓库入库会重新编号，结算去向以局内原 UID 为准。
	var delivered: bool = receipt.get("target")=="carried" and receipt.get(LockedStore.MARK)==s.key_id and receipt.get("def")==s.item
	print("end ",mode," ",f.result.outcome," ",delivered," ",received)
	t.check(f.result.is_extracted() and delivered==(mode!=2) and s.opened==(mode!=2),"撤离带回")
	t.eq(s.method,["key","back",""][mode],"方式")
	f.finish_result()


## 沿路捡的东西可能把包塞满：装不下就一件件扔掉散件腾地方
static func _equip_making_room(r: RunState,uid: int) -> bool:
	if r.equip(uid):
		return true
	for inst: ItemInstance in r.board.items():
		if not inst.def.is_bag and inst.uid!=uid:
			r.board.remove(inst.uid)
			if r.equip(uid):
				return true
	return false
