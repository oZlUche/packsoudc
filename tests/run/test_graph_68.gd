extends RefCounted

const Train := preload("res://core/battle/gear_train.gd")


static func run_card(t: TestCase) -> void:
	_test_parallel_basic(t)
	_test_parallel_merge_dedup(t)
	_test_series_basic(t)
	_test_series_two_gears(t)
	_test_loop_dedup_parallel(t)
	_test_loop_dedup_series(t)
	_test_amplify_both(t)
	_test_plain_unchanged(t)


static func _graph(relays: Array, edges: Array) -> Dictionary:
	var graph := {}
	for i in relays.size():
		graph[i] = {"pos": Vector2i(i, 0), "relay": relays[i], "edges": edges[i]}
	return graph


static func _assert_power(t: TestCase, results: Dictionary, uid: int, expected: float, msg: String) -> void:
	t.check(is_equal_approx(results.get(uid, 0.0), expected), msg)


static func _test_parallel_basic(t: TestCase) -> void:
	var graph := _graph([0.0, 0.8, 0.6, 0.4, 0.0], [[1, 2, 3], [4], [4], [4], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "parallel": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	t.eq(results.size(), 1, "并联仍只发动一次")
	_assert_power(t, results, 4, 1.3, "并联最强全额，其余各一半")


static func _test_parallel_merge_dedup(t: TestCase) -> void:
	var graph := _graph([0.0, 0.6, 0.8, 0.9, 0.0], [[1, 2], [3], [3], [4], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "parallel": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	t.eq(results.size(), 1, "汇合后只按最强单路输入一次")
	_assert_power(t, results, 4, 0.72, "并联不可重复计入合并前的弱路")


static func _test_series_basic(t: TestCase) -> void:
	var graph := _graph([0.0, 0.8, 0.0], [[1], [2], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "series": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	t.eq(results.size(), 1, "串联只发动一次")
	_assert_power(t, results, 2, 1.2, "串联一个传动零件 +50%")


static func _test_series_two_gears(t: TestCase) -> void:
	var graph := _graph([0.0, 0.8, 0.9, 0.0], [[1], [2], [3], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "series": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	_assert_power(t, results, 3, 1.44, "串联两个传动零件 +100%")


static func _test_loop_dedup_parallel(t: TestCase) -> void:
	var graph := _graph([0.0, 0.9, 0.9, 0.0], [[1], [2], [1, 3], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "parallel": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	t.eq(results.size(), 1, "并联环路不重复发动")
	_assert_power(t, results, 3, 0.81, "并联环路不重复损耗")


static func _test_loop_dedup_series(t: TestCase) -> void:
	var graph := _graph([0.0, 0.9, 0.9, 0.0], [[1], [2], [1, 3], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "series": 1}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	_assert_power(t, results, 3, 1.62, "串联环路不增加 N")


static func _test_amplify_both(t: TestCase) -> void:
	var graph := _graph([0.0, 0.8, 0.6, 0.4, 0.0], [[1, 2, 3], [4], [4], [4], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0, "parallel": 1, "amplify": 1}, [0] as Array[int], 1.5,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	_assert_power(t, results, 4, 1.4625, "并联先合计再乘增幅继承倍率")

	var graph2 := _graph([0.0, 0.8, 0.0], [[1], [2], []])
	var results2 := {}
	Train.send({"network": graph2, "cogs": 0, "series": 1, "amplify": 1}, [0] as Array[int], 2.0,
		func(uid: int, power: float) -> bool: results2[uid] = power; return true)
	_assert_power(t, results2, 2, 1.5, "串联先选路加成再乘增幅继承倍率")


static func _test_plain_unchanged(t: TestCase) -> void:
	var graph := _graph([0.0, 0.8, 0.0], [[1], [2], []])
	var results := {}
	Train.send({"network": graph, "cogs": 0}, [0] as Array[int], 1.0,
		func(uid: int, power: float) -> bool: results[uid] = power; return true)
	_assert_power(t, results, 2, 0.8, "未激活并联或串联时保持原规则")
