extends RefCounted

const Ledger := preload("res://tests/run/test_p02_ledger.gd")
const Guide := preload("res://core/run/star_guide.gd")
const Rules := preload("res://core/run/role_rules.gd")


static func run_routes(t: TestCase) -> void:
	t.begin("引星路径依赖 · 实图费用、猎手挂起、正式抵达与续玩")
	var s := Ledger.Preview._run(Ledger.Base._content(), 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.character_id = &"astrologer"
	for kind in [&"core", &"extract"]:
		var plan := Rules.guide_plan(s, kind)
		t.check(not plan.is_empty(), "生成实图路线 %s" % kind)
		if plan.is_empty():
			continue
		var path: Array[int] = []
		path.assign(plan.path)
		t.eq(path.pop_front(), s.travel.current_id, "当前起点")
		t.eq(s.map.get_node(path.back()).type, kind, "终点类型")
		var preview := ActionPreview.of(s, path)
		t.eq(int(plan.cost), preview.get(ActionPreview.ACTIONS), "路线与真实报价相同")
		t.check(not s.map.layout_meta.has("star_guide"), "比较不写状态")
		var state := {}
		t.check(Guide.select_route(state, plan), "选择")
		s.map.layout_meta["star_guide"] = state
		var trial := Ledger._reload(s)
		s.map.layout_meta.erase("star_guide")
		trial.travel.arrival_gate = func(_intent, _first): return true
		t.check(trial.travel.step_to(path.front()) and trial.travel.is_holding(), "猎手拦截")
		t.check(Rules.guide_plan(trial, kind).is_empty(), "强制交互不能重排")
		for finish in [false, true]:
			var saved := Ledger._reload(trial)
			saved.travel.on_node_event = func(_n): pass
			if finish:
				t.check(saved.travel.finish_arrival(), "放行")
			else:
				t.check(saved.travel.cancel_arrival(), "取消")
			t.eq(int(saved.map.layout_meta.star_guide.get("stars", 0)), int(finish), "正式抵达才亮一星")
			saved.dispose()
		trial.dispose()
	s.dispose()
