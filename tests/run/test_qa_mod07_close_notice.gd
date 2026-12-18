## QA-Entrust-Coverage#map-ruling-2007 P2：同一撤离点在一次有效行动前后首次由开转关，提醒一次。
## free_mode、MOD-06 候选开局（种子同 test_mod_06_policy），首入口，原地耗到剩 32（门槛 30）后：
## 移动与原地耗 2 / 4 各提醒一次；读档已关、重复、关闭或暂停倒计时不补播；读档前未关、读档后跨过照样提醒；一步跨到零提醒一次、超时一次。
## 时限、扣步、关门判断、超时次数不变。
extends RefCounted

const P := preload("res://tests/run/test_mod_06_policy.gd")


static func _spend(r: RunState, n: int) -> void:
	r.travel.wait(n, &"event")
	r.events.waited.emit(r.current_node(), n)


static func _start(c: Dictionary, ch: ChapterDef, on := true) -> RunState:
	var r: RunState = P._cand(c, ch, {"map.countdown": on}).run
	r.pick_spawn(r.map.entry_ids[0])
	return r


## 走一步（临时把首条边的耗时改成 cost，走完还原）；原地耗时走 wait
static func _act(r: RunState, mode: String, cost: int) -> void:
	if mode == "step":
		var dest: int = r.travel.available_moves()[0]
		var edge := r.map.edge_between(r.travel.current_id, dest)
		var old := edge.action_cost
		edge.action_cost = cost
		r.step_to(dest)
		edge.action_cost = old
	else:
		_spend(r, cost)


static func _watch(r: RunState, notices: Array, ends: Array) -> void:
	CountdownModule.of(r).notice.connect(func(t: String) -> void: notices.append(t))
	r.phase_changed.connect(func(_p, why) -> void: ends.append(why))


static func _reload(r: RunState, c: Dictionary, ch: ChapterDef) -> RunState:
	var d := r.to_dict()
	r.dispose()
	return RunState.from_dict(d, ch, c.items, c.enemies, c.sets)


static func run_cross_once(t: TestCase) -> void:
	t.begin("close_notice_cross_once")
	var c := P._content()
	var ch := P._chapter("free_mode")
	for mode in ["step", "wait"]:
		for cost in [2, 4]:
			var tag := "%s%d" % [mode, cost]
			var r := _start(c, ch)
			var m := CountdownModule.of(r)
			t.not_null(m, tag + " 倒计时在")
			if m == null:
				r.dispose()
				continue
			var notices := []
			var ends := []
			_watch(r, notices, ends)
			var node := r.map.get_node(m.closing_extract_id())
			var at := PaidExtracts.closes_at(node)
			t.eq(m.limit(), 60, tag + " 时限不变")
			t.eq(at, 30, tag + " 门槛不变")
			_spend(r, 28)
			t.eq(m.left(), 32, tag + " 剩 32")
			t.check(not m.extract_closed(node), tag + " 门开")
			t.eq(notices.size(), 0, tag + " 未跨过不提醒")
			_act(r, mode, cost)
			t.eq(m.left(), 32 - cost, tag + " 扣步不变")
			t.check(m.extract_closed(node), tag + " 门关")
			t.eq(notices.size(), 1, tag + " 首次由开转关提醒一次")
			_act(r, mode, 1)
			t.eq(notices.size(), 1, tag + " 关后再走不重播")
			# 读档：已关不补播
			for pass_no in 2:
				r = _reload(r, c, ch)
				m = CountdownModule.of(r)
				var again := []
				_watch(r, again, ends)
				t.check(m.extract_closed(r.map.get_node(node.id)), tag + " 读档 %d 仍关" % pass_no)
				_act(r, mode, 1)
				t.eq(again.size(), 0, tag + " 读档 %d 后再走不补播" % pass_no)
			_spend(r, m.left())
			_spend(r, 1)
			t.eq(m.left(), 0, tag + " 走到零")
			t.eq(ends.count(&"time_out"), 1, tag + " 超时一次")
			t.eq(notices.size(), 1, tag + " 全程一次")
			r.dispose()


static func run_reload_before_cross(t: TestCase) -> void:
	t.begin("close_notice_reload_before_cross")
	var c := P._content()
	var ch := P._chapter("free_mode")
	for cost in [2, 4]:
		var r := _start(c, ch)
		_spend(r, 28)
		for pass_no in 2:
			r = _reload(r, c, ch)
		var m := CountdownModule.of(r)
		var notices := []
		var ends := []
		_watch(r, notices, ends)
		t.eq(m.left(), 32, "读档两轮后剩 32 门开")
		_act(r, "step", cost)
		t.eq(notices.size(), 1, "读档前未关、读档后跨过 %d 提醒一次" % cost)
		r.dispose()


static func run_pause_resume(t: TestCase) -> void:
	t.begin("close_notice_pause_resume")
	var c := P._content()
	var ch := P._chapter("free_mode")
	for cost in [2, 4]:
		var r := _start(c, ch)
		var m := CountdownModule.of(r)
		var notices := []
		var ends := []
		_watch(r, notices, ends)
		_spend(r, 28)
		t.check(r.set_module_enabled(CountdownModule.ID, false), "暂停倒计时")
		_spend(r, cost)
		_spend(r, 10)
		t.eq(notices.size(), 0, "暂停期间不提醒")
		t.check(r.set_module_enabled(CountdownModule.ID, true), "恢复倒计时")
		t.eq(m.left(), 32, "恢复后仍剩 32")
		t.eq(notices.size(), 0, "恢复不补播")
		_act(r, "step", cost)
		t.eq(m.left(), 32 - cost, "恢复后下一步照常扣")
		t.eq(notices.size(), 1, "恢复后跨过 %d 提醒一次" % cost)
		r.dispose()
	# 关门线已过时暂停再恢复：不补播
	var r2 := _start(c, ch)
	var m2 := CountdownModule.of(r2)
	var n2 := []
	var e2 := []
	_watch(r2, n2, e2)
	_spend(r2, 28)
	r2.set_module_enabled(CountdownModule.ID, false)
	r2.set_module_enabled(CountdownModule.ID, true)
	_spend(r2, 4)
	t.eq(n2.size(), 1, "暂停恢复后首次跨过提醒一次")
	r2.set_module_enabled(CountdownModule.ID, false)
	r2.set_module_enabled(CountdownModule.ID, true)
	_spend(r2, 1)
	t.eq(n2.size(), 1, "已关后暂停恢复不补播")
	t.eq(m2.left(), 27, "扣步不变")
	r2.dispose()


static func run_cross_to_zero(t: TestCase) -> void:
	t.begin("close_notice_cross_to_zero")
	var c := P._content()
	var ch := P._chapter("free_mode")
	var r := _start(c, ch)
	var m := CountdownModule.of(r)
	var notices := []
	var ends := []
	_watch(r, notices, ends)
	_spend(r, 28)
	_spend(r, 32)
	t.eq(m.left(), 0, "一步到零")
	t.eq(notices.size(), 1, "一步跨过门槛到零提醒一次")
	t.eq(ends.count(&"time_out"), 1, "超时一次")
	r.dispose()
	var off := _start(c, ch, false)
	t.eq(CountdownModule.of(off), null, "关倒计时没有模块")
	_spend(off, 100)
	t.check(off.phase == RunState.Phase.ON_MAP, "关倒计时耗 100 仍在图上")
	off.dispose()
