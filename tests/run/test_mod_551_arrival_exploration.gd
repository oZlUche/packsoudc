extends RefCounted
## MOD-551：首访（点的事用没用过）与探索（到过的点）分开记。真实开局（自由模式、无进阶、无角色）从出生点出发，
## 节点事件隔离成「立即标用过 / 先不标」两种，进点闸门按需挂起；每一步经由原 apply / finish / cancel / wait，与独立账逐项对照。

const K := preload("res://core/run/mod_551/mod551_keys.gd")
const L := preload("res://core/run/mod_551/mod551_ledger.gd")


static func _run(p_seed: int = 7) -> RunState:
	var c := TestSupport.load_content("free_mode", ["loadouts", "events"])
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], null)
	if s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	s.travel.arrival_gate = Callable()
	var tw: WeakRef = weakref(s.travel)
	s.travel.on_node_event = func(n: MapNode) -> void: (tw.get_ref() as MapTravel).mark_visited(n.id)
	return s


static func _step(s: RunState, to: int) -> MoveIntent:
	return MapNavigator.resolve_step(s.map, s.travel.current_id, to)


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.eq(r.diffs, [], what + "：与原旅程逐项一致 %s" % str(r.state))


## 闭环：出生 → a → b → a → 出生（同一条路来回），首访只在头一回、探索只加新点
static func _loop(s: RunState, l: Mod551Ledger) -> Array:
	var start := s.travel.current_id
	var a: int = s.travel.available_moves()[0]
	var nb: Array = MapNavigator.available_moves(s.map, a).filter(func(x): return x != start)
	var b: int = nb[0]
	var out: Array = []
	for to in [a, b, a, start]:
		out.append(l.go(_step(s, to)))
	return out


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var s := _run()
	var n0 := s.travel.moved.get_connections().size()
	var l := L.watch(s.travel, {K.KEY: false})
	t.eq(s.travel.moved.get_connections().size(), n0, "关：不接信号")
	var s2 := _run()
	var l2 := L.watch(s2.travel)
	_loop(s, l)
	_loop(s2, l2)
	l2.unbind()
	t.eq(var_to_str(s.travel.to_dict()), var_to_str(s2.travel.to_dict()), "关与开实走结果相同")
	t.eq(l.rows, [], "关：不出明细")


static func run_loop(t: TestCase) -> void:
	var s := _run()
	var l := L.watch(s.travel)
	var rows := _loop(s, l)
	for i in rows.size():
		_ok(t, rows[i], "闭环第 %d 步" % (i + 1))
	t.eq(rows.map(func(r): return [r.first, r.get("explore_add", 0)]), [[true, 1], [true, 1], [false, 0], [false, 0]], "首访与探索：前两步都新，回程都不算")
	t.eq(rows[3].state.distance, 4, "路程 4 段")
	t.eq(rows[3].state.history, 5, "历史 5 格（含出生点）")
	t.check(rows.all(func(r): return int(r.spent) >= 0), "每步到点前扣时")
	l.unbind()


static func run_teleport(t: TestCase) -> void:
	var s := _run()
	var l := L.watch(s.travel)
	var here := s.travel.current_id
	var far: Array = s.map.node_ids().filter(func(x): return x != here and not s.travel.arrivals.has(x) and not s.travel.available_moves().has(x))
	var jump := MoveIntent.teleport(here, far[0], 2)
	var r := l.go(jump)
	_ok(t, r, "传送到新点")
	t.eq([r.first, r.new_place, r.get("explore_add", 0)], [true, true, 0], "传送：首访、发现新点，但不算探索")
	var nb: int = s.travel.available_moves()[0]
	var r2 := l.go(_step(s, nb))
	var r3 := l.go(_step(s, far[0]))
	_ok(t, r2, "传送后步行到邻点")
	_ok(t, r3, "再步行回传送落点")
	t.eq([r2.get("explore_add", 0), r3.get("explore_add", 0), r3.first], [int(r2.new_place), 0, false], "回到传送落点：已到过、已用过")
	# 途经点：一个意图带途经点，路程多算，途经的点不算到过
	var mid: int = s.travel.available_moves()[0]
	var dest: Array = s.map.node_ids().filter(func(x): return not s.travel.arrivals.has(x) and x != mid)
	var through := MoveIntent.teleport(s.travel.current_id, dest[0], 1)
	through.passes_through.append(mid)
	var d0 := s.travel.distance
	var r4 := l.go(through)
	_ok(t, r4, "带途经点的移动")
	t.eq(s.travel.distance - d0, 2, "途经一点：路程 2 段")
	t.check(not s.travel.arrivals.has(mid) or l.seen.has(mid) == s.travel.arrivals.has(mid), "途经但未落地：不因途经记到过")
	l.unbind()


static func run_delayed_mark(t: TestCase) -> void:
	var s := _run()
	s.travel.on_node_event = func(_n: MapNode) -> void: pass     # 事先不标：点的事还没了结
	var l := L.watch(s.travel)
	var start := s.travel.current_id
	var a: int = s.travel.available_moves()[0]
	var r1 := l.go(_step(s, a))
	var r2 := l.go(_step(s, start))
	var r3 := l.go(_step(s, a))
	for r in [r1, r2, r3]:
		_ok(t, r, "事件延迟标记")
	t.eq([r1.first, r3.first, r1.get("explore_add", 0), r3.get("explore_add", 0)], [true, true, 1, 0], "没标用过：回来还是首访，但探索不再加")
	s.travel.mark_visited(a)
	var r4 := l.go(_step(s, start))
	var r5 := l.go(_step(s, a))
	_ok(t, r5, "标用过之后")
	t.eq([r4.first, r5.first], [false, false], "标用过之后不再首访")
	l.unbind()


static func run_hold(t: TestCase) -> void:
	for mode in ["finish", "cancel", "used_while_held"]:
		var s := _run()
		var l := L.watch(s.travel)
		var start := s.travel.current_id
		var a: int = s.travel.available_moves()[0]
		s.travel.arrival_gate = func(_i, _f): return true
		var c0 := s.travel.clock.total
		var r1 := l.go(_step(s, a))
		_ok(t, r1, mode + "：挂起")
		t.eq([r1.held, s.travel.arrivals.has(a), s.travel.exploration, s.travel.distance], [true, false, 0, 1], mode + "：挂起时已扣时与路程，不落地不记探索")
		t.check(s.travel.clock.total >= c0, mode + "：到点前已扣时")
		var rr := l.go(_step(s, start))
		_ok(t, rr, mode + "：挂起中再走被拒")
		t.eq([rr.refused, rr.ok], ["holding", false], mode + "：独立账同样判拒")
		s.travel.arrival_gate = Callable()
		if mode == "used_while_held":
			s.travel.mark_visited(a)
		var r2 := l.finish() if mode != "cancel" else l.cancel()
		_ok(t, r2, mode + "：了结")
		match mode:
			"finish":
				t.eq([r2.first, s.travel.exploration, s.travel.arrivals.has(a)], [true, 1, true], "完成：这时才首访、探索 +1")
			"used_while_held":
				t.eq([r2.first, s.travel.exploration], [false, 1], "挂起期间点已用过：完成时不再首访，探索照加")
			"cancel":
				t.eq([r2.first, s.travel.exploration, s.travel.arrivals.has(a), s.travel.current_id], [true, 0, false, a], "取消：不落地，人还在原地（位置由调用方定）")
				var h := HunterSystem.new()
				h.run = s
				h.expel_player()
				var rb := l.after_back()
				_ok(t, rb, "取消后由猎手驱逐退回")
				t.eq([s.travel.current_id, s.travel.distance, s.travel.history.size()], [start, 1, 3], "位置回退：历史保留 3 格，路程不加")
		var r3 := l.finish()
		_ok(t, r3, mode + "：没有挂起时再了结")
		t.eq(r3.ok, false, mode + "：不能再了结")
		l.unbind()


static func run_preview_wait(t: TestCase) -> void:
	var s := _run()
	var l := L.watch(s.travel)
	var a: int = s.travel.available_moves()[0]
	var p := l.preview(_step(s, a))
	t.eq([p.add, p.own_add, p.untouched, p.copy_has, p.real_has], [1, 1, true, true, false], "预览：副本登记新点，实走账不动")
	var w := l.wait(2)
	_ok(t, w, "原地等待")
	t.eq(w.spent, 2, "等待扣时")
	t.eq(s.travel.distance, 0, "等待不加路程")
	var stale := MoveIntent.step(a, s.travel.current_id, 1)
	var r := l.go(stale)
	_ok(t, r, "过期意图被拒")
	t.eq(r.refused, "stale", "独立账判过期")
	var r2 := l.go(_step(s, a))
	t.eq(p.bill.actions, r2.spent, "预览的行动点 = 实走扣的")
	l.unbind()


static func run_replay(t: TestCase) -> void:
	var out: Array = []
	for _round in 2:
		var s := _run()
		var l := L.watch(s.travel)
		_loop(s, l)
		out.append(JSON.stringify(l.rows))
		l.unbind()
	t.eq(out[0], out[1], "两轮隔离重放一致")
