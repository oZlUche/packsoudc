extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
const L := preload("res://core/run/locked_store.gd")


static func _saved(r: RunState,s: Dictionary) -> Dictionary:
	var state := L.snapshot(r,s)
	var raw := r.to_dict().duplicate(true)
	raw.locked_store = state
	return raw


static func _restore(r: RunState,d: Dictionary) -> RunState:
	return RunState.from_dict(d,r.chapter,r.items,r.enemies,r.sets)


static func _check(t: TestCase,r: RunState,s: Dictionary) -> void:
	var raw := _saved(r,s)
	var copy := _restore(r,raw)
	t.check(copy!=null and L.read(copy,raw)==s,"合法恢复 "+str(s))
	if copy!=null:
		copy.dispose()


static func _damage(t: TestCase,r: RunState,s: Dictionary) -> void:
	var ordinary := ItemInstance.create(r.items.get_def(s.item))
	t.check(r.storage.admit(ordinary),"普通同物")
	r.record_source(ordinary,"loot")
	for field in ["opened","key_id","uid","source","container","box","phase","duplicate","missing"]:
		var d := _saved(r,s)
		match field:
			"opened": d.locked_store.opened = false
			"key_id": d.locked_store.key_id = "other"
			"uid": d.locked_store.uid = ordinary.uid
			"source": d.item_sources[str(s.uid)].source = "loot"
			"container": d.pending_loot.items[0].uid = s.uid+500
			"box": d.pending_loot.id += 1
			"phase": d.locked_store.phase = "closed"
			"duplicate": d.storage.items.append(d.pending_loot.items[0].duplicate(true))
			"missing": d.erase("locked_store")
		for round_id in 2:
			var copy := _restore(r,d)
			if copy==null:
				t.check(false,"异常影响主档")
				return
			var bad := L.read(copy,d)
			t.check(bad.is_empty() and not L.settle(copy,bad) and not L.settle(copy,bad),field+" 封仓")
			t.check(copy.storage.has_item(ordinary.uid) and copy.pending_loot!=null and copy.pending_loot.item_count()==1,field+" 保留原物")
			d = copy.to_dict().duplicate(true)
			copy.dispose()


static func run_protocol(t: TestCase) -> void:
	t.begin("锁门仓独立状态与双重读档")
	var c := TestSupport.load_content("free_mode",["loadouts","events","difficulties"])
	for mode in ["key","back","cancel","deviate","pass","early"]:
		var f := S.flow(c,"store47")
		var r := f.begin(c.chapter,N._kit(c),13,[],null,[],c.difficulties[0])
		f.pick_spawn(r.map.entry_ids[0])
		var old_mult := r.travel.action_cost_mult
		r.travel.action_cost_mult = 1000
		t.check(L.offer(r).is_empty() and r.map.get_node(17).content.has("caravan_until"),"走不通保留商队")
		r.travel.action_cost_mult = old_mult
		var s := L.offer(r)
		if s.is_empty():
			t.check(false,"种子 13 缺站")
			return
		# 独立协议测试不派普通事件。使用原移动、挂起、恢复与取消信号。
		r.travel.on_node_event = Callable()
		r.travel.moved.connect(func(intent, _first): L.arrived(r,s,intent))
		r.travel.arrival_cancelled.connect(func(_intent,_first): L.cancel(r,s))
		var path: Array = s.paths[0 if mode=="key" else 1].duplicate()
		if mode=="early":
			path = [4,16,5,6]
		if mode=="deviate":
			path = [4,16,17,5,16,5,6]
		for dest in path.slice(1):
			L.departing(r,s,dest,mode=="pass" and dest==5)
			r.travel.arrival_gate = func(_intent,_first): return dest==6
			t.check(r.travel.step_to(dest),"移动到 "+str(dest))
			if r.travel.is_holding():
				t.check(not L.settle(r,s) and not s.opened,"挂起不能开")
				_check(t,r,s)
				if mode=="cancel":
					r.travel.cancel_arrival()
				else:
					r.travel.finish_arrival()
			L.settle(r,s)
			if s.opened or dest==s.sites[0] or s.stage==2:
				_check(t,r,s)
			if s.opened or dest==6:
				break
		t.eq(s.opened,mode in ["key","back"],mode)
		if s.opened:
			t.eq(s.method,mode,"开仓路径")
			t.check(not L.settle(r,s),"仅一次")
			var repeat := [5,6] if mode=="key" else [5,17]
			if mode=="back":
				var front: Array = s.paths[0]
				var leg := front.slice(front.find(s.sites[0]),front.find(17)+1)
				leg.reverse()
				repeat.append_array(leg.slice(1))
			var original_uid: int = s.uid
			r.travel.arrival_gate = Callable()
			for dest in repeat:
				L.departing(r,s,dest,false)
				t.check(r.travel.step_to(dest) and not L.settle(r,s),"换路不重开")
			t.check(r.pending_loot.has_item(original_uid) and L._issued(r).size()==1 and (s.key_at>=0)==(mode=="key"),"原箱唯一，后门开仓不补钥")
			var copy := _restore(r,_saved(r,s))
			var original := copy.board
			copy.board = GridInventory.new(Vector2i.ONE)
			copy.board.set_blocked(Vector2i.ZERO,true)
			t.check(copy.take_loot(s.uid) and not copy.equip(s.uid) and copy.storage.has_item(s.uid),"满包留地面")
			copy.board = original
			t.check(copy.equip(s.uid),"整理后装包")
			var acquired := L.snapshot(copy,copy.locked_store)
			t.check(acquired.get("phase")=="closed_out","取货终态")
			_check(t,copy,acquired)
			copy.fail(&"battle")
			var lost := RunResult.settle(copy)
			t.check(not lost.is_extracted() and lost.destinations.get(s.uid,{}).get("target")=="lost","战败损失")
			copy.dispose()
			_damage(t,r,s)
			r.storage.capacity = r.storage.item_count()
			t.check(not r.take_loot(s.uid) and r.pending_loot.has_item(s.uid),"满地面不吞货")
			r.discard_loot()
			t.check(not L.settle(r,s) and r.pending_loot==null,"放弃不再发")
			_check(t,r,s)
		r.dispose()
		S.cleanup("store47")
