extends RefCounted
## MAP07-A 船身：每 4 点换一次、存读不变；往高处走多花 1 点；低舷高舷的搜索次数；绳梯；三种船身的战前与开战同一个摆法、打完背包不变；别的章节没有。

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const PREFIX := "map07_hull"
const HULK := &"stranded_hulk"


static func _start(sid: StringName = &"large") -> GameFlow:
	var f := S.flow(Base._content(), PREFIX)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	f.meta.grant_unlock(&"main:stranded_hulk")
	var rs := f.begin(f.chapter_of(HULK), null, 5, [], null, [], null, sid)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	return f


## 行动钟拨到 [param total]
static func _at(rs: RunState, total: int) -> void:
	rs.travel.clock.total = total


static func _cost(rs: RunState, from: int, to: int) -> int:
	return int(rs.travel.quote(MapNavigator.resolve_step(rs.map, from, to), rs.travel.paid_steps)["actions"])


static func run_clock(t: TestCase) -> void:
	t.begin("MAP07-A 船身：左倾、放平、右倾、放平，每 4 点换；存读不变；别的章节没有、也不多存")
	var f := _start()
	var rs := f.run
	var hull := HullModule.of(rs)
	t.not_null(hull, "船骸有船身")
	var seen := []
	for total in 17:
		_at(rs, total)
		seen.append(hull.low())
	t.eq(seen, [-1, -1, -1, -1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, -1], "一轮 16 点")
	_at(rs, 7)
	t.eq([hull.left(), hull.coming(2)], [1, [1, 0]], "还差几点、后面两次")
	_at(rs, 9)
	var back := RunSave.from_text(RunSave.to_text(rs), rs.items, rs.enemies, rs.sets)
	t.eq([HullModule.of(back).low(), HullModule.of(back).left()], [1, 3], "存读后不变")
	back.dispose()
	var plain := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var other := S.flow(plain, PREFIX).begin(plain.chapter, null, 5)
	t.check(HullModule.of(other) == null and not (other.to_dict()["modules"] as Dictionary).has("hull"), "废墟没有船身，存档里也没有")
	t.check(other.battle_board() == other.board and not other.travel.step_extra.is_valid(), "废墟开战用的就是背包本身，走路没有多花")
	S.cleanup(PREFIX)


static func run_steps(t: TestCase) -> void:
	t.begin("MAP07-A 走路：往高的一边多花 1 点，往低处、舷梯、放平都不多花；预告和真走一致")
	var rs := _start().run
	var bad := []
	var tried := {}
	for total in [0, 4, 8]:
		_at(rs, total)
		var low := HullModule.of(rs).low()
		for from: int in rs.map.node_ids():
			for to: int in rs.map.neighbors(from):
				var a: Dictionary = rs.map.get_node(from).layout
				var b: Dictionary = rs.map.get_node(to).layout
				var side := 0 if int(a["row"]) != int(b["row"]) else signi(int(b["col"]) - int(a["col"]))
				var want := MapNavigator.resolve_step(rs.map, from, to).action_cost + int(low != 0 and side == -low)
				tried[[low, side]] = true
				if _cost(rs, from, to) != want:
					bad.append([total, from, to])
	t.eq(bad, [], "每条路都对")
	t.eq(tried.size(), 9, "三种船身 × 往左、往右、上下都试过")
	_at(rs, 0)
	var here := rs.travel.current_id
	var up := -1
	for id in rs.travel.available_moves():
		if int(rs.map.get_node(id).layout["row"]) == int(rs.map.get_node(here).layout["row"]) and int(rs.map.get_node(id).layout["col"]) > int(rs.map.get_node(here).layout["col"]):
			up = id
	var told := ActionPreview.of(rs, [up] as Array[int])
	t.check(rs.travel.step_to(up), "往右舷走一步")
	t.eq([rs.travel.clock.total, int(told[ActionPreview.ACTIONS])], [2, 2], "左倾时往右舷：预告 2，真花 2")
	S.cleanup(PREFIX)


static func run_search(t: TestCase) -> void:
	t.begin("MAP07-A 搜索：低舷多 1 次、高舷少 1 次、船中不变，最少 1 次；开搜以后船歪了、存读了都不变")
	var rs := _start().run
	var node := MapNode.new()
	for id: int in rs.map.node_ids():
		if rs.map.get_node(id).type == &"search":
			node = rs.map.get_node(id)
	var base := rs.events.rules.search.max_searches + rs.hooks.run_context().extra_searches
	var got := {}
	for side in [-1, 0, 1]:
		for total in [0, 4, 8]:
			_at(rs, total)
			node.layout["side"] = side
			node.content.erase(HullModule.KEY)
			var s := rs.events._search_session(node)
			rs.events.search_opened.emit(node, s)
			got[[side, total]] = s.max_total() - base
	t.eq(got, {[-1, 0]: 1, [-1, 4]: 0, [-1, 8]: -1, [0, 0]: 0, [0, 4]: 0, [0, 8]: 0, [1, 0]: -1, [1, 4]: 0, [1, 8]: 1}, "九种")
	_at(rs, 8)
	node.layout["side"] = -1
	node.content[HullModule.KEY] = 1
	var again := rs.events._search_session(node)
	rs.events.search_opened.emit(node, again)
	t.eq(again.max_total() - base, 1, "左倾时开的搜，船歪到右边再打开还是多 1 次")
	node.content["search_max"] = 1
	node.content[HullModule.KEY] = -1
	var least := rs.events._search_session(node)
	rs.events.search_opened.emit(node, least)
	t.eq(least.max_total(), 1 + rs.hooks.run_context().extra_searches, "最少 1 次")
	S.cleanup(PREFIX)


static func run_ladder(t: TestCase) -> void:
	t.begin("MAP07-A 绳梯：右倾时够不着，别的时候能撤；吊臂一直能用；关闭前至少有一段够得着")
	var f := _start()
	var rs := f.run
	var ladder: MapNode = null
	var crane: MapNode = null
	for id: int in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type == &"extract":
			if PaidExtracts.is_ladder(n):
				ladder = n
			else:
				crane = n
	t.eq([PaidExtracts.fee_of(ladder), PaidExtracts.fee_of(crane) > 0], [0, true], "绳梯免费，吊臂收钱")
	var out := []
	for total in [0, 4, 8, 12]:
		_at(rs, total)
		out.append([rs.hooks.extract_out_of_reach(ladder), rs.hooks.extract_out_of_reach(crane)])
	t.eq(out, [[false, false], [false, false], [true, false], [false, false]], "只有右倾够不着绳梯")
	rs.travel.current_id = ladder.id
	_at(rs, 8)
	t.check(not rs.try_extract() and not rs.is_over(), "右倾：撤不了，留在原地")
	var ask := ExtractOpen.new()
	var ctx := EventContext.new()
	ctx.hooks = rs.hooks
	ctx.node = ladder
	t.eq([ask.check(ctx), ask.describe_in(ctx)], [false, UiText.t("hull.ladder_out")], "选项灰掉，写明原因")
	_at(rs, 12)
	t.check(rs.try_extract(), "放平：能撤")
	for sid: StringName in [&"small", &"medium", &"large"]:
		var run := _start(sid).run
		var hull := HullModule.of(run)
		var cd := CountdownModule.of(run)
		var node: MapNode = null
		for id: int in run.map.node_ids():
			if PaidExtracts.is_ladder(run.map.get_node(id)):
				node = run.map.get_node(id)
		var open := 0
		for total in 60:
			_at(run, total)
			if not cd.extract_closed(node) and not hull.out_of_reach(node):
				open += 1
		t.check(open >= 8, "%s：关闭前有 %d 点够得着" % [sid, open])
	S.cleanup(PREFIX)


static func _spots(g: GridInventory) -> Dictionary:
	var out := {}
	for it: ItemInstance in g.items():
		out[it.uid] = [it.origin, it.rotation]
	return out


static func run_battle(t: TestCase) -> void:
	t.begin("MAP07-A 开战：三种船身，战前看到的、敌情用的、战斗里的是同一个摆法；打完背包逐格不变")
	var f := _start()
	var rs := f.run
	var fight: MapNode = null
	for id: int in rs.map.node_ids():
		if rs.map.get_node(id).type == &"battle" and fight == null:
			fight = rs.map.get_node(id)
	rs.board.clear()
	for x in [0, 3]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 0), 0)
	var blade := ItemInstance.create(rs.items.get_def(&"shortsword"))
	var shield := ItemInstance.create(rs.items.get_def(&"round_shield"))
	t.check(rs.board.place(blade, Vector2i(2, 0), 0) and rs.board.place(shield, Vector2i(3, 0), 0), "剑和盾摆在中间")
	var home := _spots(rs.board)
	for row in [[0, -1, 0, 1], [4, 0, 2, 3], [8, 1, 3, 4]]:
		_at(rs, row[0])
		var seen := _spots(rs.battle_board())
		t.eq([seen[blade.uid][0].x, seen[shield.uid][0].x], [row[2], row[3]], "行动钟 %d：滑到的位置" % row[0])
		t.eq(_spots(rs.compile_player(true).board), seen, "行动钟 %d：预览编译的就是它" % row[0])
		t.eq(_spots(rs.battle_board(row[1])), seen, "行动钟 %d：背包页切到这种看到的也是它" % row[0])
		var before := fight.state
		rs.events._fight(fight, &"battle", fight.content, null, 0)
		t.eq(_spots((rs.events.last_battle["player"] as CombatantSpec).board), seen, "行动钟 %d：真打用的也是它" % row[0])
		fight.state = before
		t.eq(_spots(rs.board), home, "行动钟 %d：打完背包逐格不变" % row[0])
		t.check(rs.board.get_item(blade.uid) == blade and rs.board.get_item(shield.uid) == shield, "还是原来那两件")
	S.cleanup(PREFIX)
