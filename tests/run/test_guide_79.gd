extends RefCounted

const MapGraph := preload('res://core/map/map_graph.gd')
const MapNode := preload('res://core/map/map_node.gd')
const MapNavigator := preload('res://core/map/map_navigator.gd')
const MapTravel := preload('res://core/run/map_travel.gd')
const MoveIntent := preload('res://core/run/move_intent.gd')
const PaidExtracts := preload('res://core/run/paid_extracts.gd')
const StarGuide := preload('res://core/run/star_guide.gd')


static func run_card(t: TestCase) -> void:
	t.begin('star_guide 04P2 路线与里程')
	_test_plan_basic(t)
	_test_fee_closure_preferred(t)
	_test_select_and_arrive(t)
	_test_deviation_break_locked(t)
	_test_visited_and_json(t)
	_test_regressions(t)


static func _add_node(g: MapGraph, id: int, type: StringName) -> void:
	var n := MapNode.new()
	n.id = id
	n.type = type
	g.add_node(n)


static func _test_plan_basic(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('battle'))
	_add_node(g, 3, StringName('extract'))
	_add_node(g, 4, StringName('core'))
	g.connect_nodes(1, 2, StringName('road'), 2)
	g.connect_nodes(2, 3, StringName('road'), 3)
	g.connect_nodes(1, 4, StringName('road'), 6)
	g.entry_ids = [1] as Array[int]
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)

	var plan_extract := StarGuide.plan(travel, StringName('extract'), -1, 0, Callable(), -1)
	t.check(not plan_extract.is_empty(), '有撤离路线')
	t.eq(int(plan_extract.get('target', -1)), 3, '撤离终点')
	t.eq(int(plan_extract.get('fee', 0)), 0, '免费撤离')
	t.eq(int(plan_extract.get('cost', 0)), 5, '撤离耗时2+3')
	t.eq((plan_extract.get('path', []) as Array).size(), 3, '含起点路径')
	t.eq(int((plan_extract.get('path', []) as Array)[0]), 1, '起点')
	t.eq(int((plan_extract.get('path', []) as Array).back()), 3, '路径终点')

	var plan_core := StarGuide.plan(travel, StringName('core'), -1, 0, Callable(), -1)
	t.check(not plan_core.is_empty(), '有核心路线')
	t.eq(int(plan_core.get('target', -1)), 4, '核心终点')
	t.eq(int(plan_core.get('cost', 0)), 6, '核心直达耗时6')
	t.eq(int((plan_core.get('path', []) as Array).back()), 4, '核心路径终点')

	var g2 := MapGraph.new()
	_add_node(g2, 1, StringName('search'))
	_add_node(g2, 2, StringName('core'))
	g2.connect_nodes(1, 2, StringName('road'), 1)
	g2.entry_ids = [1] as Array[int]
	var travel2 := MapTravel.new(g2, null, 1)
	travel2.start_at(1)
	t.eq(StarGuide.plan(travel2, StringName('extract'), -1, 0, Callable(), -1), {}, '无出口无撤离路线')
	t.check(not StarGuide.plan(travel2, StringName('core'), -1, 0, Callable(), -1).is_empty(), '有核心仍可规划')
	t.eq(StarGuide.plan(travel2, StringName('bad'), -1, 0, Callable(), -1), {}, '未知类型无路线')


static func _test_fee_closure_preferred(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('search'))
	_add_node(g, 3, StringName('extract'))
	_add_node(g, 4, StringName('extract'))
	g.connect_nodes(1, 2, StringName('road'), 1)
	g.connect_nodes(2, 3, StringName('road'), 1)
	g.connect_nodes(2, 4, StringName('road'), 1)
	g.entry_ids = [1] as Array[int]
	g.get_node(3).content['fee'] = 30
	g.get_node(4).content['fee'] = 5
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)

	var p_afford := StarGuide.plan(travel, StringName('extract'), -1, 10, Callable(), 3)
	t.eq(int(p_afford.get('target', -1)), 4, '钱不够时跳过preferred')
	t.eq(int(p_afford.get('fee', 0)), 5, '费用5')

	var p_none := StarGuide.plan(travel, StringName('extract'), -1, 2, Callable(), -1)
	t.check(not p_none.is_empty(), '钱不足仍返回缺额提示')
	t.eq(int(p_none.get('fee_shortfall', 0)), 3, '缺额提示为3')

	var p_pref := StarGuide.plan(travel, StringName('extract'), -1, 40, Callable(), 3)
	t.eq(int(p_pref.get('target', -1)), 3, '同类preferred优先')

	var g2 := MapGraph.new()
	_add_node(g2, 1, StringName('search'))
	_add_node(g2, 2, StringName('extract'))
	g2.connect_nodes(1, 2, StringName('road'), 5)
	g2.entry_ids = [1] as Array[int]
	g2.get_node(2).content['closes_at'] = 6
	var travel2 := MapTravel.new(g2, null, 1)
	travel2.start_at(1)
	var delta := func(a: int, b: int) -> int: return maxi(0, b - a)
	t.eq(StarGuide.plan(travel2, StringName('extract'), 10, 0, delta, -1), {}, '临界关闭无路线')
	var p_open := StarGuide.plan(travel2, StringName('extract'), 12, 0, delta, -1)
	t.check(not p_open.is_empty(), '关闭前到达可行')
	t.eq(int(p_open.get('cost', 0)), 5, '关闭路线耗时')


static func _test_select_and_arrive(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('battle'))
	_add_node(g, 3, StringName('search'))
	_add_node(g, 4, StringName('core'))
	g.connect_nodes(1, 2, StringName('road'), 1)
	g.connect_nodes(2, 3, StringName('road'), 1)
	g.connect_nodes(3, 4, StringName('road'), 1)
	g.entry_ids = [1] as Array[int]
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)

	var plan := StarGuide.plan(travel, StringName('core'), -1, 0, Callable(), -1)
	var state: Dictionary = {}
	t.check(StarGuide.select_route(state, plan), '复制保存路线')
	t.eq(int(state.get('lit', -1)), 0, '起点断点')
	t.eq(int(state.get('stars', 0)), 0, '初始零星')
	t.check(not bool(state.get('locked', false)), '首步前未锁')
	t.eq(String(StarGuide.hint(state)).contains('下一站 2'), true, '提示下一站2')

	var r1: Dictionary = StarGuide.arrive(state, MoveIntent.step(1, 2, 1))
	t.eq(int(r1.get('gained', -1)), 1, '首步新增一星')
	t.eq(int(state.get('stars', 0)), 1, '累计一星')
	t.check(bool(state.get('locked', false)), '首步后锁定')
	t.eq(int(r1.get('reached', 0)), 0, '未到终点')

	var other: Dictionary = plan.duplicate()
	other['target'] = 99
	t.check(not StarGuide.select_route(state, other), '锁定后不可重抽')

	var json: String = JSON.stringify(state)
	var restored: Dictionary = JSON.parse_string(json) as Dictionary
	var r_dup: Dictionary = StarGuide.arrive(restored, MoveIntent.step(1, 2, 1))
	t.eq(int(r_dup.get('gained', -1)), 0, 'JSON读档重复不补发')
	t.eq(int(restored.get('stars', 0)), 1, '重复后星数不变')

	var r2: Dictionary = StarGuide.arrive(restored, MoveIntent.step(2, 3, 1))
	t.eq(int(r2.get('gained', -1)), 1, '第二站一星')
	var r3: Dictionary = StarGuide.arrive(restored, MoveIntent.step(3, 4, 1))
	t.eq(int(r3.get('gained', -1)), 1, '终点一星')
	t.eq(int(r3.get('reached', 0)), 1, '终点标记')
	t.eq(int(restored.get('stars', 0)), 3, '总星数三')
	t.eq(String(StarGuide.hint(restored)).contains('终点'), true, '提示已到终点')


static func _test_deviation_break_locked(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('search'))
	_add_node(g, 3, StringName('search'))
	_add_node(g, 4, StringName('core'))
	_add_node(g, 5, StringName('search'))
	g.connect_nodes(1, 2, StringName('road'), 1)
	g.connect_nodes(2, 3, StringName('road'), 1)
	g.connect_nodes(3, 4, StringName('road'), 1)
	g.connect_nodes(2, 5, StringName('road'), 1)
	g.connect_nodes(5, 3, StringName('road'), 1)
	g.entry_ids = [1] as Array[int]
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)

	var plan := StarGuide.plan(travel, StringName('core'), -1, 0, Callable(), -1)
	var s_jump: Dictionary = {}
	StarGuide.select_route(s_jump, plan)
	StarGuide.arrive(s_jump, MoveIntent.step(1, 2, 1))
	var rr := StarGuide.arrive(s_jump, MoveIntent.step(2, 5, 1))
	t.eq(int(rr.get('gained', -1)), 0, '偏航不加星')
	t.check(bool(rr.get('deviation', false)), '标记偏航')
	var rj := StarGuide.arrive(s_jump, MoveIntent.step(5, 3, 1))
	t.eq(int(rj.get('gained', -1)), 0, '跳点不补奖')
	t.check(bool(rj.get('deviation', false)), '跳点仍偏航')

	var s_back: Dictionary = {}
	StarGuide.select_route(s_back, plan)
	StarGuide.arrive(s_back, MoveIntent.step(1, 2, 1))
	StarGuide.arrive(s_back, MoveIntent.step(2, 5, 1))
	var rb := StarGuide.arrive(s_back, MoveIntent.step(5, 2, 1))
	t.check(not bool(rb.get('deviation', false)), '回到断点解除偏航')
	var rs := StarGuide.arrive(s_back, MoveIntent.step(2, 3, 1))
	t.eq(int(rs.get('gained', -1)), 1, '回断点后沿指定边恢复加星')


static func _test_visited_and_json(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('search'))
	_add_node(g, 3, StringName('extract'))
	g.connect_nodes(1, 2, StringName('road'), 1)
	g.connect_nodes(2, 3, StringName('road'), 1)
	g.entry_ids = [1] as Array[int]
	g.get_node(2).state = MapNode.State.VISITED
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)
	var p := StarGuide.plan(travel, StringName('extract'), -1, 0, Callable(), -1)
	t.check(not p.is_empty(), '途经已访点仍可规划')
	t.eq(int((p.get('path', []) as Array).back()), 3, '路径可达已访点后的终点')

	var state: Dictionary = {}
	StarGuide.select_route(state, p)
	StarGuide.arrive(state, MoveIntent.step(1, 2, 1))
	var saved: String = JSON.stringify(state)
	var readback: Dictionary = JSON.parse_string(saved) as Dictionary
	var dup: Dictionary = StarGuide.arrive(readback, MoveIntent.step(2, 3, 1))
	t.eq(int(dup.get('gained', -1)), 1, 'JSON后继续不丢星')
	t.eq(int(readback.get('stars', 0)), 2, 'JSON后总星数')


static func _test_regressions(t: TestCase) -> void:
	var g := MapGraph.new()
	_add_node(g, 1, StringName('search'))
	_add_node(g, 2, StringName('battle'))
	_add_node(g, 3, StringName('extract'))
	g.connect_nodes(1, 2, StringName('road'), 2)
	g.entry_ids = [1] as Array[int]
	var travel := MapTravel.new(g, null, 1)
	travel.start_at(1)
	t.eq(StarGuide.plan(travel, StringName('extract'), -1, 0, Callable(), -1), {}, '不可达终点无路线')

	var g2 := MapGraph.new()
	_add_node(g2, 1, StringName('search'))
	_add_node(g2, 2, StringName('search'))
	_add_node(g2, 3, StringName('extract'))
	_add_node(g2, 4, StringName('extract'))
	g2.connect_nodes(1, 2, StringName('road'), 1)
	g2.connect_nodes(2, 3, StringName('road'), 1)
	g2.connect_nodes(2, 4, StringName('road'), 4)
	g2.entry_ids = [1] as Array[int]
	var travel2 := MapTravel.new(g2, null, 1)
	travel2.start_at(1)
	var p2 := StarGuide.plan(travel2, StringName('extract'), -1, 0, Callable(), -1)
	t.eq(int(p2.get('target', -1)), 3, '130%过滤超绕行')
	t.eq(int(p2.get('cost', 0)), 2, '最短路径')

	var delta := func(a: int, b: int) -> int: return maxi(0, b - a)
	t.check(StarGuide.plan(travel2, &"extract", 2, 0, delta).is_empty(), "到站归零无路线")
	g2.get_node(3).content["closes_at"] = 8
	t.eq(StarGuide.plan(travel2, &"extract", 10, 0, delta).get("target"), 4, "近门已关仍能走远路")
	var bypass := {}
	StarGuide.select_route(bypass, p2)
	t.check(not StarGuide.arrive(bypass, MoveIntent.teleport(1, 3, 1)).reached, "传送终点不发")
	t.check(not StarGuide.arrive(bypass, MoveIntent.step(1, 3, 1)).reached, "偏航终点不发")
	var g3 := MapGraph.new()
	var ids: Array[int] = [1, 2, 3, 4, 5, 6, 7]
	for id in ids:
		_add_node(g3, id, StringName('search') if id != 7 else StringName('core'))
	for i in range(ids.size() - 1):
		g3.connect_nodes(ids[i], ids[i + 1], StringName('road'), 1)
	g3.entry_ids = [1] as Array[int]
	var travel3 := MapTravel.new(g3, null, 1)
	travel3.start_at(1)
	var p3 := StarGuide.plan(travel3, StringName('core'), -1, 0, Callable(), -1)
	var s3: Dictionary = {}
	StarGuide.select_route(s3, p3)
	for i in range(1, 4):
		var r := StarGuide.arrive(s3, MoveIntent.step(i, i + 1, 1))
		if i == 3:
			t.eq(int(r.get('milestone', 0)), 3, '第3步里程碑返回')
	for i in range(4, 7):
		var r := StarGuide.arrive(s3, MoveIntent.step(i, i + 1, 1))
		if i == 6:
			t.eq(int(r.get('milestone', 0)), 6, '第6步里程碑返回')
	t.eq(int(s3.get('stars', 0)), 6, '六星')
	var again: Dictionary = JSON.parse_string(JSON.stringify(s3))
	t.check(not StarGuide.arrive(again, MoveIntent.step(6, 7, 1)).reached, "读档终点不重发")
	var directed := MapGraph.new()
	_add_node(directed, 1, &"search")
	_add_node(directed, 2, &"core")
	_add_node(directed, 3, &"extract")
	directed.connect_nodes(1, 2).directed = true
	directed.connect_nodes(2, 3).directed = true
	directed.connect_nodes(3, 1).directed = true
	var tr := MapTravel.new(directed, null, 1)
	tr.start_at(1)
	t.eq(StarGuide.plan(tr, &"core", -1, 0, Callable()).get("target"), 2, "单向边正向可达")
	t.check(StarGuide.plan(tr, &"extract", -1, 0, Callable()).is_empty(), "不逆行也不穿核心")
	tr.free_step_every = 2
	tr.paid_steps = 2
	t.eq(StarGuide.plan(tr, &"core", 1, 0, Callable()).get("cost"), 0, "免费步最后一点可达")
	tr.paid_steps = 0
	t.check(StarGuide.plan(tr, &"core", 1, 0, Callable()).is_empty(), "付费步归零不可达")
