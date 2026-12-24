extends RefCounted

const StarSwap = preload("res://core/run/star_swap.gd")


static func _node(id: int, type: StringName, tier: int = 0, danger: int = 0, cseed: int = 0, visited: bool = false) -> MapNode:
	var n := MapNode.new()
	n.id = id
	n.type = type
	n.tier = tier
	n.danger = danger
	n.content_seed = cseed
	n.state = MapNode.State.VISITED if visited else MapNode.State.UNVISITED
	return n


static func _snap(n: MapNode) -> Dictionary:
	return {
		"id": n.id,
		"type": String(n.type),
		"danger": n.danger,
		"zone": n.zone,
		"tier": n.tier,
		"erosion_band": n.erosion_band,
		"content_seed": n.content_seed,
		"content": var_to_str(n.content),
		"state": n.state,
		"layout": var_to_str(n.layout),
		"produce": var_to_str(n.produce)
	}


static func _expect_node(t: TestCase, n: MapNode, s: Dictionary) -> void:
	t.eq(n.id, int(s["id"]), 'node id unchanged')
	t.eq(String(n.type), String(s["type"]), 'node type unchanged')
	t.eq(n.danger, int(s["danger"]), 'node danger unchanged')
	t.eq(n.zone, int(s["zone"]), 'node zone unchanged')
	t.eq(n.tier, int(s["tier"]), 'node tier unchanged')
	t.eq(n.erosion_band, int(s["erosion_band"]), 'node erosion band unchanged')
	t.eq(n.content_seed, int(s["content_seed"]), 'node content seed unchanged')
	t.eq(var_to_str(n.content), String(s["content"]), 'node content unchanged')
	t.eq(n.state, int(s["state"]), 'node state unchanged')
	t.eq(var_to_str(n.layout), String(s["layout"]), 'node layout unchanged')
	t.eq(var_to_str(n.produce), String(s["produce"]), 'node produce unchanged')


static func _expect_reject(t: TestCase, a: MapNode, b: MapNode, meta: Dictionary, free: bool, remaining: int) -> void:
	var sa: Dictionary = {}
	var sb: Dictionary = {}
	if a != null:
		sa = _snap(a)
	if b != null:
		sb = _snap(b)
	var sm: String = var_to_str(meta)
	t.check(not StarSwap.exchange(a, b, meta, free, remaining), 'rejected exchange returns false')
	if a != null:
		_expect_node(t, a, sa)
	if b != null:
		_expect_node(t, b, sb)
	t.eq(var_to_str(meta), sm, 'rejected exchange keeps meta unchanged')


static func _test_paid(t: TestCase) -> void:
	var a := _node(101, &"battle", 1, 1, 11)
	a.content = {"marker": "A", "enemy": "goblin"}
	a.produce = {"metal": 2.0}
	a.zone = 2
	a.erosion_band = 3
	a.layout = {"slot": 1}

	var b := _node(202, &"shop", 1, 1, 22)
	b.content = {"marker": "B", "stock": ["potion"]}
	b.produce = {"cloth": 1.0}
	b.zone = 5
	b.erosion_band = 7
	b.layout = {"slot": 9}

	var meta := {"route_ready": true, "stars_used": 2}
	t.check(StarSwap.exchange(a, b, meta, false, 1), 'paid exchange succeeds')

	t.eq(a.id, 101, 'first node id stays in place')
	t.eq(b.id, 202, 'second node id stays in place')
	t.eq(a.type, &"shop", 'first node receives second type')
	t.eq(b.type, &"battle", 'second node receives first type')
	t.eq(a.content_seed, 22, 'first node receives second content seed')
	t.eq(b.content_seed, 11, 'second node receives first content seed')

	t.eq(a.content.get("marker"), "B", 'first node receives second content')
	t.check(a.content.has("stock"), 'first node receives stock content')
	t.check(not a.content.has("enemy"), 'first node loses original enemy content')
	t.eq(a.content.get("recharted"), true, 'first point is marked recharted')
	t.check(not a.content.has("route_free"), 'paid exchange does not mark route free')

	t.eq(b.content.get("marker"), "A", 'second node receives first content')
	t.check(b.content.has("enemy"), 'second node receives enemy content')
	t.check(not b.content.has("stock"), 'second node loses original stock content')
	t.check(b.content.has("recharted"), 'second point stores recharted key')
	t.eq(b.content.get("recharted"), false, 'second point recharted value is false')

	t.eq(a.produce.get("metal"), 2.0, 'first produce stays at first node')
	t.check(not a.produce.has("cloth"), 'first produce does not receive second produce')
	t.eq(b.produce.get("cloth"), 1.0, 'second produce stays at second node')
	t.check(not b.produce.has("metal"), 'second produce does not receive first produce')
	t.eq(a.zone, 2, 'first zone stays in place')
	t.eq(b.zone, 5, 'second zone stays in place')
	t.eq(a.erosion_band, 3, 'first erosion band stays in place')
	t.eq(b.erosion_band, 7, 'second erosion band stays in place')
	t.eq(a.layout.get("slot"), 1, 'first layout stays in place')
	t.eq(b.layout.get("slot"), 9, 'second layout stays in place')
	t.eq(a.state, MapNode.State.UNVISITED, 'first node remains unvisited')
	t.eq(b.state, MapNode.State.UNVISITED, 'second node remains unvisited')

	t.eq(meta.get("route_ready"), true, 'paid exchange keeps route ready')
	t.eq(int(meta.get("stars_used", -1)), 3, 'paid exchange spends one normal quota')
	t.check(not meta.has("star_credit"), 'paid exchange has no star credit')

	_expect_reject(t, a, b, meta, false, 1)


static func _test_free(t: TestCase) -> void:
	var a := _node(1, &"event", 0, 0, 31)
	a.content = {"marker": "A"}
	var b := _node(2, &"search", 0, 0, 32)
	b.content = {"marker": "B"}
	var meta := {"route_ready": true, "stars_used": 4, "star_credit": true}

	t.check(StarSwap.exchange(a, b, meta, true, 0), 'route free exchange succeeds')
	t.eq(meta.get("route_ready"), false, 'route free exchange consumes route ready')
	t.check(meta.has("star_credit"), 'route free exchange keeps star credit')
	t.eq(meta.get("star_credit"), true, 'route free exchange preserves credit value')
	t.eq(int(meta.get("stars_used", -1)), 4, 'route free exchange does not spend normal quota')
	t.eq(a.content.get("recharted"), true, 'route free first point is marked recharted')
	t.eq(a.content.get("route_free"), true, 'route free first point is marked route free')
	t.check(b.content.has("recharted"), 'route free second point stores recharted key')
	t.eq(b.content.get("recharted"), false, 'route free second point recharted value is false')
	t.check(not b.content.has("route_free"), 'route free second point is not marked route free')


static func _test_credit(t: TestCase) -> void:
	var a := _node(3, &"battle", 0, 0, 41)
	a.content = {"marker": "A"}
	var b := _node(4, &"shop", 0, 0, 42)
	b.content = {"marker": "B"}
	var meta := {"route_ready": true, "stars_used": 7, "star_credit": "token"}

	t.check(StarSwap.exchange(a, b, meta, false, 0), 'star credit exchange succeeds')
	t.check(not meta.has("star_credit"), 'star credit is consumed')
	t.eq(meta.get("route_ready"), true, 'star credit exchange keeps route ready')
	t.eq(int(meta.get("stars_used", -1)), 7, 'star credit exchange does not spend normal quota')
	t.eq(a.content.get("recharted"), true, 'star credit first point is marked recharted')
	t.check(a.content.has("route_free"), 'star credit first point has route free marker')
	t.eq(a.content.get("route_free"), true, 'star credit first point route free is true')
	t.check(b.content.has("recharted"), 'star credit second point stores recharted key')
	t.eq(b.content.get("recharted"), false, 'star credit second point recharted value is false')
	t.check(not b.content.has("route_free"), 'star credit second point is not marked route free')


static func _test_credit_exchange_route_free(t: TestCase) -> void:
	var a := _node(51, &"search", 1, 2, 151)
	a.content = {"marker": "search_content"}
	a.produce = {"herb": 1.0}
	var b := _node(52, &"event", 1, 2, 152)
	b.content = {"marker": "event_content"}
	b.produce = {"lens": 2.0}
	var meta := {"star_credit": true}

	t.check(StarSwap.exchange(a, b, meta, false, 1), 'credit only exchange succeeds')
	t.eq(a.type, &"event", 'credit only first point receives event type')
	t.eq(b.type, &"search", 'credit only second point receives search type')
	t.eq(a.content.get("marker"), "event_content", 'credit only first point receives event content')
	t.eq(b.content.get("marker"), "search_content", 'credit only second point receives search content')
	t.eq(a.content.get("recharted"), true, 'credit only first point is marked recharted')
	t.check(a.content.has("route_free"), 'credit only first point has route free marker')
	t.eq(a.content.get("route_free"), true, 'credit only first point route free is true')
	t.check(b.content.has("recharted"), 'credit only second point stores recharted key')
	t.eq(b.content.get("recharted"), false, 'credit only second point recharted value is false')
	t.check(not b.content.has("route_free"), 'credit only second point has no route free marker')
	t.check(not meta.has("star_credit"), 'credit only meta consumes star credit')
	t.check(not meta.has("route_ready"), 'credit only meta does not add route ready')
	t.check(not meta.has("stars_used"), 'credit only meta does not add stars used')
	t.eq(a.produce.get("herb"), 1.0, 'credit only first produce stays in place')
	t.eq(b.produce.get("lens"), 2.0, 'credit only second produce stays in place')

	_expect_reject(t, a, b, meta, false, 1)


static func _test_failures(t: TestCase) -> void:
	var qa := _node(90, &"battle", 0, 0)
	var qb := _node(91, &"shop", 0, 0)
	var quota_meta := {"route_ready": true, "stars_used": 2}
	_expect_reject(t, qa, qb, quota_meta, false, 0)
	_expect_reject(t, qa, qb, quota_meta, false, -1)

	var fail_meta := {"route_ready": true, "stars_used": 0}
	var b := _node(6, &"shop")
	_expect_reject(t, null, b, fail_meta, false, 1)
	_expect_reject(t, b, null, fail_meta, false, 1)

	var same_id_a := _node(7, &"battle")
	var same_id_b := _node(7, &"shop")
	_expect_reject(t, same_id_a, same_id_b, fail_meta, false, 1)

	var same_type_a := _node(8, &"battle")
	var same_type_b := _node(9, &"battle")
	_expect_reject(t, same_type_a, same_type_b, fail_meta, false, 1)

	var tier_a := _node(10, &"battle", 0, 0)
	var tier_b := _node(11, &"shop", 1, 0)
	_expect_reject(t, tier_a, tier_b, fail_meta, false, 1)

	var danger_a := _node(12, &"battle", 0, 0)
	var danger_b := _node(13, &"shop", 0, 1)
	_expect_reject(t, danger_a, danger_b, fail_meta, false, 1)

	var visited_a := _node(14, &"battle", 0, 0, 0, true)
	var visited_b := _node(15, &"shop")
	_expect_reject(t, visited_a, visited_b, fail_meta, false, 1)

	var rech_a := _node(16, &"battle")
	rech_a.content = {"recharted": false}
	var rech_b := _node(17, &"shop")
	_expect_reject(t, rech_a, rech_b, fail_meta, false, 1)

	var rech2_a := _node(18, &"battle")
	var rech2_b := _node(19, &"shop")
	rech2_b.content = {"recharted": true}
	_expect_reject(t, rech2_a, rech2_b, fail_meta, false, 1)


static func _test_save_load(t: TestCase) -> void:
	var a0 := _node(301, &"event", 1, 2, 91)
	a0.content = {"kind": "old_event", "step": 3}
	a0.produce = {"lens": 1.0}
	a0.zone = 4
	a0.erosion_band = 5
	a0.layout = {"row": 9}

	var b0 := _node(402, &"rest", 1, 2, 92)
	b0.content = {"kind": "old_rest", "stock": 1}
	b0.produce = {"mirror": 2.0}
	b0.zone = 8
	b0.erosion_band = 11
	b0.layout = {"row": 12}

	var a := MapNode.from_dict(a0.to_dict())
	var b := MapNode.from_dict(b0.to_dict())
	t.eq(String(a.type), "event", 'loaded first type matches')
	t.eq(String(b.type), "rest", 'loaded second type matches')
	t.eq(a.content.get("kind"), "old_event", 'loaded first content matches')
	t.eq(b.content.get("kind"), "old_rest", 'loaded second content matches')

	var meta := {"route_ready": true, "stars_used": 5}
	t.check(StarSwap.exchange(a, b, meta, false, 2), 'save load exchange succeeds')
	t.eq(int(meta.get("stars_used", -1)), 6, 'save load exchange spends one quota')

	var ar := MapNode.from_dict(a.to_dict())
	var br := MapNode.from_dict(b.to_dict())
	t.eq(String(ar.type), "rest", 'reloaded first type is swapped')
	t.eq(String(br.type), "event", 'reloaded second type is swapped')
	t.eq(ar.content_seed, 92, 'reloaded first seed is swapped')
	t.eq(br.content_seed, 91, 'reloaded second seed is swapped')
	t.eq(ar.content.get("kind"), "old_rest", 'reloaded first content is swapped')
	t.eq(ar.content.get("stock"), 1, 'reloaded first swapped content is intact')
	t.check(ar.content.has("recharted"), 'reloaded first has recharted key')
	t.eq(ar.content.get("recharted"), true, 'reloaded first is marked recharted')
	t.eq(br.content.get("kind"), "old_event", 'reloaded second content is swapped')
	t.eq(br.content.get("step"), 3, 'reloaded second swapped content is intact')
	t.check(br.content.has("recharted"), 'reloaded second has recharted key')
	t.eq(br.content.get("recharted"), false, 'reloaded second recharted value is false')

	t.eq(ar.produce.get("lens"), 1.0, 'reloaded first produce stays in place')
	t.check(not ar.produce.has("mirror"), 'reloaded first produce not swapped')
	t.eq(br.produce.get("mirror"), 2.0, 'reloaded second produce stays in place')
	t.check(not br.produce.has("lens"), 'reloaded second produce not swapped')
	t.eq(ar.zone, 4, 'reloaded first zone stays in place')
	t.eq(br.zone, 8, 'reloaded second zone stays in place')
	t.eq(ar.erosion_band, 5, 'reloaded first erosion band stays in place')
	t.eq(br.erosion_band, 11, 'reloaded second erosion band stays in place')
	t.eq(ar.id, 301, 'reloaded first id stays in place')
	t.eq(br.id, 402, 'reloaded second id stays in place')
	t.eq(ar.state, MapNode.State.UNVISITED, 'reloaded first remains unvisited')
	t.eq(br.state, MapNode.State.UNVISITED, 'reloaded second remains unvisited')

	_expect_reject(t, ar, br, meta, false, 1)


static func run_card(t: TestCase) -> void:
	_test_paid(t)
	_test_free(t)
	_test_credit(t)
	_test_credit_exchange_route_free(t)
	_test_failures(t)
	_test_save_load(t)
