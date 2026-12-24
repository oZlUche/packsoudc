extends RefCounted

const StarPairGraph = preload("res://core/run/star_pair_graph.gd")

static func run_card(t: TestCase) -> void:
	t.check(_test_empty(t), "空图应无配对")
	t.check(_test_actual_directed(t), "实际单向远方配对")
	t.check(_test_single_direction(t), "同向连接")
	t.check(_test_remote_pair(t), "远端第二点")
	t.check(_test_unique_supply_excluded(t), "唯一补给排除且起点不作为第二端")
	t.check(_test_unreachable(t), "不可达路径返回空")
	t.check(_test_same_type_excluded(t), "同类不可配对")
	t.check(_test_excluded_by_storage(t), "存放物外部排除")
	t.check(_test_visited_excluded(t), "已访点排除")
	t.check(_test_tier_danger_mismatch(t), "跨档不可配对")
	t.check(_test_recharted_excluded(t), "recharted键即使false也排除")
	t.check(_test_locked_excluded(t), "锁定排除")
	t.check(_test_start_excluded_second(t), "起点不作为第二端")
	t.check(_test_multiple_supply_allowed(t), "多个补给可参与换命")
	t.check(_test_path_directed(t), "路径尊重有向边")

static func _node(id: int, type: StringName, tier: int = 0, danger: int = 0) -> MapNode:
	var n := MapNode.new()
	n.id = id
	n.type = type
	n.tier = tier
	n.danger = danger
	n.state = MapNode.State.UNVISITED
	return n

static func _chain(g: MapGraph, types: Array) -> void:
	for i in range(types.size()):
		g.add_node(_node(i + 1, types[i], 0, 0))
	for i in range(types.size() - 1):
		g.connect_nodes(i + 1, i + 2)

static func _directed(g: MapGraph, from_id: int, to_id: int) -> void:
	var e := MapEdge.new()
	e.from_id = from_id
	e.to_id = to_id
	e.directed = true
	g.add_edge(e)

static func _test_empty(_t: TestCase) -> bool:
	var g := MapGraph.new()
	var pairs := StarPairGraph.pairs(g, 1, 4, {})
	return pairs.is_empty()

static func _test_actual_directed(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"event"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event"))
	g.add_node(_node(4, &"event"))
	_directed(g, 1, 2)
	_directed(g, 1, 3)
	_directed(g, 3, 4)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return pairs.has(2) and (pairs[2] as Array).has(3) and pairs.has(4) and (pairs[4] as Array).has(2)

static func _test_single_direction(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event"))
	_directed(g, 1, 2)
	g.connect_nodes(2, 3)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return pairs.has(2) and (pairs[2] as Array).has(3) and pairs.has(3) and (pairs[3] as Array).has(2)

static func _test_remote_pair(_t: TestCase) -> bool:
	var g := MapGraph.new()
	_chain(g, [&"battle", &"search", &"event", &"shop", &"search"])
	var pairs := StarPairGraph.pairs(g, 1, 4, {})
	return pairs.has(3) and (pairs[3] as Array).has(5)

static func _test_unique_supply_excluded(_t: TestCase) -> bool:
	var g := MapGraph.new()
	_chain(g, [&"battle", &"shop", &"event"])
	var pairs := StarPairGraph.pairs(g, 1, 3, {})
	return not pairs.has(3)

static func _test_unreachable(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event"))
	g.add_node(_node(4, &"rest"))
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var p := StarPairGraph.path(g, 1, 4)
	return p.is_empty()

static func _test_same_type_excluded(_t: TestCase) -> bool:
	var g := MapGraph.new()
	_chain(g, [&"battle", &"battle", &"battle"])
	var pairs := StarPairGraph.pairs(g, 1, 3, {})
	return pairs.is_empty()

static func _test_excluded_by_storage(_t: TestCase) -> bool:
	var g := MapGraph.new()
	_chain(g, [&"battle", &"search", &"event"])
	var pairs := StarPairGraph.pairs(g, 1, 3, {2: true})
	return not pairs.has(3)

static func _test_visited_excluded(_t: TestCase) -> bool:
	var g := MapGraph.new()
	_chain(g, [&"battle", &"search", &"event"])
	(g.get_node(2) as MapNode).state = MapNode.State.VISITED
	var pairs := StarPairGraph.pairs(g, 1, 3, {})
	return not pairs.has(3)

static func _test_tier_danger_mismatch(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event", 1, 0))
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return not pairs.has(3)

static func _test_recharted_excluded(_t: TestCase) -> bool:
	var g := MapGraph.new()
	var n3 := _node(3, &"event")
	n3.content["recharted"] = false
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(n3)
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return not pairs.has(3)

static func _test_locked_excluded(_t: TestCase) -> bool:
	var g := MapGraph.new()
	var n3 := _node(3, &"event")
	n3.content["locked"] = true
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(n3)
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return not pairs.has(3)

static func _test_start_excluded_second(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event"))
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var pairs := StarPairGraph.pairs(g, 1, 2, {})
	return pairs.has(2) and not (pairs[2] as Array).has(1)

static func _test_multiple_supply_allowed(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"shop"))
	g.add_node(_node(3, &"shop"))
	g.add_node(_node(4, &"event"))
	g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	g.connect_nodes(3, 4)
	var pairs := StarPairGraph.pairs(g, 1, 3, {})
	return pairs.has(4) and (pairs[4] as Array).has(2)

static func _test_path_directed(_t: TestCase) -> bool:
	var g := MapGraph.new()
	g.add_node(_node(1, &"battle"))
	g.add_node(_node(2, &"search"))
	g.add_node(_node(3, &"event"))
	_directed(g, 1, 2)
	g.connect_nodes(2, 3)
	var p1 := StarPairGraph.path(g, 1, 2)
	var p2 := StarPairGraph.path(g, 2, 1)
	return p1.size() == 2 and int(p1[0]) == 1 and int(p1[1]) == 2 and p2.is_empty()
