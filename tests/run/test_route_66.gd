extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func run_card(t: TestCase) -> void:
	t.begin("占星师04P1 择路：同类首访获得免费改星")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, "star_route_65")
	var run := f.begin(c.chapter, kit, 7)
	if run == null:
		t.check(false, "开局")
		return
	f.pick_spawn(run.map.entry_ids[0])
	run.character_id = &"astrologer"
	var lv := LevelModule.of(run)
	t.not_null(lv, "有等级模块")
	if lv == null:
		Support.cleanup("star_route_65")
		return

	var base := 910000
	var a1 := _add_node(run, base + 1, &"battle")
	var a2 := _add_node(run, base + 2, &"battle")
	AstrologerChart.route_arrive(run, MoveIntent.step(0, a1.id, 1))
	AstrologerChart.route_arrive(run, MoveIntent.step(0, a2.id, 1))
	t.check(not AstrologerChart.route_free(run), "无牌首访不记录")

	lv.taken["card_astrologer_route"] = 1
	var b1 := _add_node(run, base + 3, &"battle")
	AstrologerChart.route_arrive(run, MoveIntent.step(0, b1.id, 1))
	t.check(not AstrologerChart.route_free(run), "拿牌后首次同类未成对")

	var c1 := _add_node(run, base + 4, &"chest")
	AstrologerChart.route_arrive(run, MoveIntent.step(0, c1.id, 1))
	t.check(not AstrologerChart.route_free(run), "不同类型重置最近记录")

	var tele := _add_node(run, base + 5, &"chest")
	AstrologerChart.route_arrive(run, MoveIntent.teleport(0, tele.id, 1))
	if not run.map.goal_ids.is_empty():
		AstrologerChart.route_arrive(run, MoveIntent.step(0, int(run.map.goal_ids[0]), 1))
	t.check(not AstrologerChart.route_free(run), "传送与目标点不计入配对")

	var c2 := _add_node(run, base + 6, &"chest")
	lv.taken["card_astrologer_fulfill"] = 1
	run.map.layout_meta["star_visits"] = 7
	run.map.layout_meta["stars_used"] = 0
	run.map.layout_meta.erase("star_credit")
	AstrologerChart.first_step(run, MoveIntent.step(0, c2.id, 1))
	t.eq(int(run.map.layout_meta.get("star_visits", -1)), 0, "应验清空访问计数")
	t.check(bool(run.map.layout_meta.get("star_credit", false)), "应验清空返还星")
	AstrologerChart.route_arrive(run, MoveIntent.step(0, c2.id, 1))
	t.check(AstrologerChart.route_free(run), "应验清空不影响择路配对并得到免费")

	run.map.layout_meta["stars_used"] = 99
	t.eq(AstrologerChart.stars(run), 0, "stars保持常规次数且不含免费")
	var target := _live_target(run)
	t.check(target >= 0, "有可达未访目标")
	if target >= 0:
		t.check(AstrologerChart.targets(run).has(target), "常规次数耗尽时免费目标仍可选")

		lv.paused = true
		t.check(not AstrologerChart.route_free(run), "暂停时免费不可用")
		t.check(not AstrologerChart.targets(run).has(target), "暂停时不出免费目标")
		t.check(not AstrologerChart.rechart(run, target, 0), "暂停时不可免费改星")
		lv.paused = false
		t.check(AstrologerChart.route_free(run), "恢复后免费资格保留")

		lv.taken["card_astrologer_route"] = 0
		t.check(not AstrologerChart.route_free(run), "择路牌失效时免费不可用")
		t.check(not AstrologerChart.targets(run).has(target), "择路牌失效时不出免费目标")
		t.check(not AstrologerChart.rechart(run, target, 0), "择路牌失效时不可消耗免费")
		lv.taken["card_astrologer_route"] = 1
		t.check(AstrologerChart.route_free(run), "择路牌恢复后免费资格保留")

		t.check(not AstrologerChart.rechart(run, target, -1), "无效选项失败")
		t.check(AstrologerChart.route_free(run), "失败不消耗免费资格")
		var target_node := run.map.get_node(target)
		var choices := AstrologerChart.options(run, target_node)
		t.check(not choices.is_empty(), "目标有可改类型")
		if not choices.is_empty():
			var used_before := int(run.map.layout_meta.get("stars_used", 0))
			var credit_before := bool(run.map.layout_meta.get("star_credit", false))
			t.check(AstrologerChart.rechart(run, target, 0), "免费改星成功")
			t.check(bool(target_node.content.get("recharted", false)), "目标已改星")
			t.check(bool(target_node.content.get("route_free", false)), "成功节点标记route_free")
			t.eq(int(run.map.layout_meta.get("stars_used", 0)), used_before, "免费不计常规消耗")
			t.check(not AstrologerChart.route_free(run), "免费资格已消耗")
			t.eq(bool(run.map.layout_meta.get("star_credit", false)), credit_before, "不改应验返还状态")
			t.check(credit_before and bool(run.map.layout_meta.get("star_credit", false)), "应验返星仍保留")
			t.eq(AstrologerChart.targets(run).size(), 0, "零常规且无免费时无目标")

	var d1 := _add_node(run, base + 7, &"battle")
	var d2 := _add_node(run, base + 8, &"battle")
	AstrologerChart.route_arrive(run, MoveIntent.step(0, d1.id, 1))
	AstrologerChart.route_arrive(run, MoveIntent.step(0, d2.id, 1))
	t.check(not AstrologerChart.route_free(run), "每章最多获得一次免费")

	f.to_main_menu()
	Support.cleanup("star_route_65")


static func _add_node(run: RunState, id: int, kind: StringName) -> MapNode:
	var node := MapNode.new()
	node.id = id
	node.type = kind
	node.state = MapNode.State.UNVISITED
	run.map.nodes[id] = node
	return node


static func _live_target(run: RunState) -> int:
	var stored := NodeStorageModule.of(run)
	for raw in run.travel.available_moves():
		var id := int(raw)
		if id in run.map.goal_ids:
			continue
		var node := run.map.get_node(id)
		if node == null or node.state != MapNode.State.UNVISITED:
			continue
		if stored != null and not stored.stored_at(id).is_empty():
			continue
		node.type = &"battle"
		node.content.clear()
		if not AstrologerChart.options(run, node).is_empty():
			return id
	return -1
