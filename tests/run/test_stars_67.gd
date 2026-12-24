extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func run_card(t: TestCase) -> void:
	t.begin("占星师04P5 连星：首访组合、暂停停用、消耗与换图")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, "star_sequence_66")
	var run := f.begin(c.chapter, kit, 7)
	if run == null:
		t.check(false, "开局")
		return
	f.pick_spawn(run.map.entry_ids[0])
	run.character_id = &"astrologer"
	var lv := LevelModule.of(run)
	t.not_null(lv, "有等级模块")
	if lv == null:
		Support.cleanup("star_sequence_66")
		return
	run.map.layout_meta.erase("sequence")
	lv.taken["card_astrologer_sequence"] = 0
	lv.taken["card_astrologer_route"] = 0
	lv.paused = false
	var base := 920000

	var n0 := _add_node(run, base + 1, &"battle")
	_step(run, n0)
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "无牌不产生连星")
	t.check(AstrologerChart.sequence_hint(run).find("战斗") < 0, "无牌不显示连星进度")
	lv.taken["card_astrologer_sequence"] = 1
	lv.taken["card_astrologer_route"] = 1
	_step(run, n0)
	t.check(AstrologerChart.sequence_hint(run).find("战斗") < 0, "停用期间首访不补记，回访不占位")

	var b1 := _add_node(run, base + 2, &"battle")
	_step(run, b1)
	var b2 := _add_node(run, base + 3, &"battle")
	_step(run, b2)
	t.check(AstrologerChart.route_free(run), "两次同类首访仍触发择路免费")
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "两站未结算")
	t.check(AstrologerChart.sequence_hint(run).find("2/3") >= 0, "提示两站进度")

	lv.paused = true
	var bp := _add_node(run, base + 4, &"battle")
	_step(run, bp)
	t.check(not AstrologerChart.route_free(run), "暂停停用择路")
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "暂停不可用")
	t.check(AstrologerChart.sequence_hint(run).find("2/3") >= 0, "暂停保留进度")
	lv.paused = false

	var b3 := _add_node(run, base + 5, &"battle")
	_step(run, b3)
	t.check(AstrologerChart.sequence_ready(run, "orion"), "第三站同类形成猎户座当站可用")
	t.check(AstrologerChart.route_free(run), "连星不消费择路免费")
	t.check(AstrologerChart.sequence_hint(run).find("猎户座") >= 0, "提示待用猎户座")
	t.check(not AstrologerChart.sequence_ready(run, "libra"), "猎户座不误成天秤座")
	t.check(not AstrologerChart.sequence_ready(run, "unknown"), "未知连星键不可用")
	t.check(not AstrologerChart.sequence_spend(run, "unknown"), "未知连星键不可消费")
	t.check(AstrologerChart.sequence_spend(run, "orion"), "猎户座一次性消费成功")
	t.check(not AstrologerChart.sequence_spend(run, "orion"), "猎户座不可重复消费")
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "消费后待用移除")
	t.check(AstrologerChart.route_free(run), "连星消费不影响择路免费")

	var c1 := _add_node(run, base + 6, &"battle")
	var c2 := _add_node(run, base + 7, &"battle")
	var c3 := _add_node(run, base + 8, &"battle")
	_step(run, c1)
	_step(run, c2)
	_step(run, c3)
	t.check(AstrologerChart.sequence_ready(run, "orion"), "再次形成猎户座")
	lv.paused = true
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "暂停时待用不可用")
	t.check(not AstrologerChart.sequence_spend(run, "orion"), "暂停时不消耗待用")
	lv.paused = false
	t.check(AstrologerChart.sequence_ready(run, "orion"), "暂停后奖励保留")
	lv.taken["card_astrologer_sequence"] = 0
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "牌停用不可用")
	t.check(not AstrologerChart.sequence_spend(run, "orion"), "牌停用不消费奖励")
	t.check(AstrologerChart.sequence_hint(run).find("猎户座") >= 0, "牌停用仍保留并显示奖励")
	lv.taken["card_astrologer_sequence"] = 1
	t.check(AstrologerChart.sequence_ready(run, "orion"), "牌恢复奖励仍在")

	var d1 := _add_node(run, base + 9, &"battle")
	var d2 := _add_node(run, base + 10, &"battle")
	var d3 := _add_node(run, base + 11, &"battle")
	_step(run, d1)
	_step(run, d2)
	_step(run, d3)
	t.check(AstrologerChart.sequence_ready(run, "orion"), "同类奖励最多一份")
	t.check(AstrologerChart.sequence_spend(run, "orion"), "重复获得后只消费一份")
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "不叠加第二份猎户座")

	var e1 := _add_node(run, base + 12, &"search")
	_step(run, e1)
	var e2 := _add_node(run, base + 13, &"event")
	_step(run, e2)
	t.check(AstrologerChart.sequence_hint(run).find("2/3") >= 0, "搜索与事件累计两站")

	var wait_node := _add_node(run, base + 14, &"battle")
	AstrologerChart.route_arrive(run, MoveIntent.step(wait_node.id, wait_node.id, 1))
	var tele_node := _add_node(run, base + 15, &"battle")
	AstrologerChart.route_arrive(run, MoveIntent.teleport(0, tele_node.id, 1))
	var special_node := _add_node(run, base + 16, &"special")
	_step(run, special_node)
	if not run.map.goal_ids.is_empty():
		AstrologerChart.route_arrive(run, MoveIntent.step(0, int(run.map.goal_ids[0]), 1))
	_step(run, e2)
	t.check(AstrologerChart.sequence_hint(run).find("2/3") >= 0, "等待/传送/特殊/核心/回访不占位不断组")

	var e3 := _add_node(run, base + 17, &"search")
	_step(run, e3)
	t.check(AstrologerChart.sequence_ready(run, "libra"), "偏航后合格首访照常结算天秤座")
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "两同一异不成猎户座")
	t.check(AstrologerChart.sequence_hint(run).find("天秤座") >= 0, "提示待用天秤座")
	t.check(AstrologerChart.sequence_spend(run, "libra"), "天秤座可消费")
	t.check(not AstrologerChart.sequence_spend(run, "libra"), "天秤座只消费一次")

	var f1 := _add_node(run, base + 18, &"shop")
	_step(run, f1)
	var f2 := _add_node(run, base + 19, &"rest")
	_step(run, f2)
	var f3 := _add_node(run, base + 20, &"battle", &"chest")
	_step(run, f3)
	t.check(AstrologerChart.sequence_ready(run, "traveler"), "按改星实际类型读取，三类各异形成旅人座")
	t.check(AstrologerChart.sequence_hint(run).find("旅人座") >= 0, "提示待用旅人座")
	t.check(AstrologerChart.sequence_spend(run, "traveler"), "旅人座可消费")
	t.check(not AstrologerChart.sequence_spend(run, "traveler"), "旅人座只消费一次")

	var g1 := _add_node(run, base + 21, &"battle")
	var g2 := _add_node(run, base + 22, &"battle")
	var g3 := _add_node(run, base + 23, &"battle")
	_step(run, g1)
	_step(run, g2)
	_step(run, g3)
	var h1 := _add_node(run, base + 24, &"battle")
	_step(run, h1)
	t.check(AstrologerChart.sequence_ready(run, "orion"), "换图前已有待用奖励")
	run.map.layout_meta.clear()
	t.check(not AstrologerChart.sequence_ready(run, "orion"), "换图清空待用奖励")
	t.check(AstrologerChart.sequence_hint(run).find("猎户座") < 0, "换图清空奖励提示")
	t.check(AstrologerChart.sequence_hint(run).find("0/3") >= 0, "换图清空进度提示")
	_step(run, h1)
	t.check(AstrologerChart.sequence_hint(run).find("1/3") >= 0, "换图后同一节点标识按新图首访计位")

	f.to_main_menu()
	Support.cleanup("star_sequence_66")


static func _add_node(run: RunState, id: int, kind: StringName, resolved: StringName = &"") -> MapNode:
	var node := MapNode.new()
	node.id = id
	node.type = kind
	node.state = MapNode.State.UNVISITED
	if resolved != &"":
		node.content["resolved_type"] = resolved
	run.map.nodes[id] = node
	return node


static func _step(run: RunState, node: MapNode) -> void:
	AstrologerChart.route_arrive(run, MoveIntent.step(0, node.id, 1))
