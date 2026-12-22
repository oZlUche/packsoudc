extends RefCounted

const Ledger := preload("res://tests/run/test_p02_ledger.gd")


static func run_gate(t: TestCase) -> void:
	t.begin("角色抵达在猎手放行之后，早于节点事件，取消与读档不多发")
	var s := Ledger.Preview._run(Ledger.Base._content(), 5)
	var start: int = s.map.entry_ids[0]
	t.check(s.pick_spawn(start), "出生")
	var dest: int = s.travel.available_moves()[0]
	var calls := []
	s.travel.entering.connect(func(_intent, _fresh, _first): calls.append("early"))
	s.travel.arrival_gate = func(_intent, _first): return true
	t.check(s.travel.step_to(dest) and s.travel.is_holding(), "移动被拦")
	t.check(calls.is_empty(), "未进入")
	for finish in [false, true]:
		var restored := Ledger._reload(s)
		var travel := restored.travel
		t.check(travel.entering.is_connected(restored._role_arrival), "读档恢复")
		travel.entering.connect(func(i, fresh, first): calls.append([i.to_id, fresh, first]))
		travel.on_node_event = func(_n): calls.append("event")
		if not finish:
			t.check(travel.cancel_arrival(), "驱逐")
			t.check(calls.is_empty(), "取消不计")
			restored.dispose()
			continue
		t.check(travel.finish_arrival(), "放行")
		t.eq(calls, [[dest, true, true], "event"], "先记首访再触发事件")
		t.check(not travel.finish_arrival(), "不可再放行")
		travel.arrival_gate = Callable()
		t.check(travel.step_to(start), "回访出生点")
		t.eq(calls.back(), [start, false, false], "按旅程区分回访")
		restored.dispose()
	s.dispose()
