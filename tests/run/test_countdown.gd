## 全局倒计时与带入预算（092 / 094 的规则；101 之后是一局的模块 [CountdownModule]）：一局总共这么多行动点，
## 归零 = 行动失败；过半关掉离出生点最近的免费撤离点；从仓库带进来的东西超出预算就按「每超多少价值 −1 步」换倒计时。
##
## 用例从 `test_author_092.gd` / `test_author_094.gd` 搬过来（102 第 A-4 条），断言一条没改。
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func run_countdown(t: TestCase) -> void:
	t.begin("倒计时 · 一局的行动点（092）：按地图规模（小 36 / 中 60 / 大 90），每走一步 -1；过半关掉离出生点最近的免费撤离点；归零 = 行动失败（time_out），保险箱里的照样带出；序章没有倒计时")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	t.eq(c.chapter.step_limit, 36, "第一章兜底 36（占位）；小图 36、中图 60、大图 90 写在规模档里")
	var f := Support.flow(c, "countdown")
	var run := f.begin(c.chapter, kit, 7)
	if run == null:
		t.check(false, "开局")
		return
	f.pick_spawn(run.map.entry_ids[0])
	var cd := CountdownModule.of(run)     # 101：倒计时是一局的模块
	t.not_null(cd, "默认清单里有倒计时")
	var limit := cd.limit()
	t.check(cd.has_countdown() and [36, 60, 90].has(limit) and cd.left() == limit, "开局倒计时 = 这个规模档的数（%d）" % limit)
	var closing := cd.closing_extract_id()
	t.check(closing >= 0, "标了一个会关的撤离点（%d）" % closing)
	if closing >= 0:
		var node := run.map.get_node(closing)
		t.check(node.type == &"extract" and PaidExtracts.fee_of(node) == 0, "是免费撤离点")
		@warning_ignore("integer_division")
		t.eq(PaidExtracts.closes_at(node), limit / 2, "倒计时剩一半时关")
		t.check(not cd.extract_closed(node), "开局没关")
		# 离出生点最近：没有别的免费撤离点比它更近
		var best := 1 << 30
		var mine := 1 << 30
		for entry in run.map.entry_ids:
			var dist := MapNavigator.distance_map(run.map, entry)
			for id in run.map.node_ids():
				var n := run.map.get_node(id)
				if n.type == &"extract" and PaidExtracts.fee_of(n) == 0 and dist.has(id):
					best = mini(best, int(dist[id]))
					if id == closing:
						mine = mini(mine, int(dist[id]))
		t.eq(mine, best, "是离出生点最近的那个")
	var first := run.travel.available_moves()[0]
	t.check(f.step_to(first), "走一步")
	NodeScreens._settle(f)
	t.eq(cd.left(), limit - run.travel.clock.total, "倒计时 = 上限 − 花掉的行动点")
	t.check(cd.left() <= limit - 1, "走一步至少 -1")
	if closing >= 0:
		@warning_ignore("integer_division")
		run.travel.clock.total = limit - limit / 2 - 1
		cd.evaluate_status()
		t.check(not cd.extract_closed(run.map.get_node(closing)), "剩一半 + 1：还开着")
		@warning_ignore("integer_division")
		run.travel.clock.total = limit - limit / 2
		cd.evaluate_status()
		t.check(cd.extract_closed(run.map.get_node(closing)), "剩一半：关了")
	# 放一件进保险箱，再让倒计时归零
	var board_item: ItemInstance = null
	for inst in run.board.items():
		if not (inst as ItemInstance).def.is_bag:
			board_item = inst
			break
	if board_item != null:
		t.check(InventoryService.transfer_auto(run.board, board_item.uid, SafeModule.of(run).inventory), "一件进了保险箱")
	run.travel.clock.total = limit - 1
	var moves := run.travel.available_moves()
	t.check(not moves.is_empty() and f.step_to(moves[0]), "最后一步")
	t.check(run.is_over() and run.phase == RunState.Phase.DEFEATED and run.end_reason == &"time_out", "归零：行动失败（time_out）")
	t.eq(cd.left(), 0, "剩 0")
	var g := 0
	while GameFlow.is_overlay(f.screen) and g < 10:
		g += 1
		f.resume()
	t.eq(f.screen, GameFlow.Screen.RESULT, "→ 结算")
	var r: RunResult = f.result
	t.check(r != null and not r.is_extracted() and r.reason == &"time_out", "结算：战败、原因 time_out")
	if board_item != null:
		t.check(r != null and r.safe_items.size() == 1 and r.safe_layout.size() == 1, "保险箱里那件在账上")
		t.eq(int(f.last_absorbed.get("safe", 0)), 1, "进了局外（safe 计 1）")
		t.check(not f.meta.has_pending_board() and (f.meta.warehouse.item_count() >= 1 or f.meta.rack.count_of(board_item.def.id) >= 1), "224 补充二：战败没有置入页，保险箱那件直接进了仓库（包进包架）")
		t.check(int(f.meta.codex.get(String(board_item.def.id), 0)) >= 1, "图鉴记了")
	t.eq(f.meta.deaths, 1, "记一败")
	# 倒计时和地图规模正相关：小图 36、中图 60（过半 30）
	var small := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small")
	if small != null:
		t.eq(CountdownModule.of(small).limit(), 36, "小型图倒计时 36")
	var mid := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"medium")
	if mid != null:
		t.eq(CountdownModule.of(mid).limit(), 60, "中型图倒计时 60")
		var mc := CountdownModule.of(mid).closing_extract_id()
		t.check(mc >= 0 and PaidExtracts.closes_at(mid.map.get_node(mc)) == 30, "中型图的撤离点剩 30 时关")
	else:
		t.uncovered("（中型图这个种子生成不出，跳过）")
	# 序章：没有倒计时、没有保险箱
	var p := RunState.start(c.prologue, 1, c.items, c.enemies, c.sets, [] as Array[StringName])
	if p != null:
		var pcd := CountdownModule.of(p)
		t.check(not pcd.has_countdown() and pcd.left() == -1 and pcd.closing_extract_id() == -1, "序章装了倒计时模块但这一章没有倒计时：不关撤离点")
		t.check(Support.safe_node(p) == null, "序章没有保险箱")
	Support.cleanup("countdown")


static func run_carry_budget(t: TestCase) -> void:
	t.begin("倒计时 · 带入预算换步数（094）：机制照旧（手搭章节 小 600 / 中 900 / 大 1200，章节兜底 600）；超出每 50 价值倒计时 −1，至少留 1；关闭的撤离点按罚后的一半；存档带着带入价值；开局屏的读数一行；225：真章节预算 0")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	# 225（作者 16:42 去掉开局带入预算）：自由模式与沙漏章都改 0 = 不限，机制留给更高难度
	for real in [c.chapter, load("res://data/chapters/clockwork_hourglass.tres")]:
		if real != null:
			t.eq(CountdownModule.budget_for(real, &""), 0, "225：%s 不限带入" % real.id)
			t.eq(CountdownModule.penalty_for(real, &"small", 99999), 0, "225：%s 带多少都不罚" % real.id)
	t.eq(String(load("res://ui/game/setup_screen.gd").carry_text(c.chapter, &"small", 9999)), "", "225：开局屏没有预算读数")
	var real_chapter: ChapterDef = c.chapter
	c.chapter = _budget_chapter(real_chapter)
	t.eq(CountdownModule.budget_for(c.chapter, &"small"), 600, "小图预算 600")
	t.eq(CountdownModule.budget_for(c.chapter, &"medium"), 900, "中图 900")
	t.eq(CountdownModule.budget_for(c.chapter, &"large"), 1200, "大图 1200")
	t.eq(CountdownModule.budget_for(c.chapter, &""), CountdownModule.budget_for(c.chapter, CountdownModule.scale_profile_of(c.chapter, &"").id), "默认规模 = 章节配置里默认那一档")
	t.eq(CountdownModule.budget_for(c.prologue, &""), 0, "序章没有预算")
	t.eq(CountdownModule.over_for(c.chapter, &"small", 420), 0, "420 没超")
	t.eq(CountdownModule.over_for(c.chapter, &"small", 750), 150, "750 超 150")
	t.eq(CountdownModule.penalty_for(c.chapter, &"small", 750), 3, "超 150 → −3 步")
	t.eq(CountdownModule.penalty_for(c.chapter, &"small", 649), 0, "超 49 不够一档：不罚")
	t.eq(CountdownModule.limit_for(c.chapter, &"small", 750), 33, "小图 36 − 3 = 33")
	t.eq(CountdownModule.limit_for(c.chapter, &"small", 600 + 50 * 100), 1, "罚到底至少留 1")
	t.eq(CountdownModule.limit_for(c.prologue, &"", 99999), 0, "序章没倒计时：还是 0")
	# 一局：带入价值进开局，倒计时与关闭的撤离点按罚后的算
	# 101：带入价值是倒计时模块的运行时输入
	var s := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small", {CountdownModule.ID: {"carry_value": 750}})
	if s == null:
		t.uncovered("（这个种子生成不出小图，跳过）")
	else:
		var cd := CountdownModule.of(s)
		t.eq(cd.carry_value, 750, "记着带入 750")
		t.eq(cd.budget(), 600, "预算 600")
		t.eq(cd.penalty_steps(), 3, "罚 3 步")
		t.eq(cd.limit(), 33, "倒计时 33")
		s.pick_spawn(s.map.entry_ids[0])
		t.eq(cd.left(), 33, "开局剩 33")
		var closing := cd.closing_extract_id()
		if closing >= 0:
			t.eq(PaidExtracts.closes_at(s.map.get_node(closing)), 16, "关闭的撤离点按 33 / 2 = 16")
		var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
		t.check(back != null and CountdownModule.of(back).carry_value == 750 and CountdownModule.of(back).limit() == 33, "存档往返：带入价值与倒计时都在（modules.countdown）")
	var plain := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small")
	if plain != null:
		t.check(CountdownModule.of(plain).carry_value == 0 and CountdownModule.of(plain).limit() == 36, "不带：不罚")
	# GameFlow.begin：按 uid 从仓库带的自动算价值
	Support.cleanup("countdown")
	var f: GameFlow = Support.flow(c, "countdown")
	f.save_path = String(Support.paths("countdown")["run"])
	f.meta_path = String(Support.paths("countdown")["meta"])
	f.settings_path = String(Support.paths("countdown")["settings"])
	var defs_added: Array = []
	var total := 0
	for id in [&"plate_cuirass", &"longsword", &"shortsword"]:
		var d: ItemDef = c.items.get_def(id)
		if d == null:
			continue
		var inst := ItemInstance.create(d)
		if f.meta.warehouse.try_add(inst, true):
			defs_added.append(inst.uid)
			total += ItemValue.of(d)
	var uids: Array[int] = []
	for u in defs_added:
		uids.append(int(u))
	var run := f.begin(c.chapter, kit, 5, uids, null, [], null, &"small")
	t.check(run != null, "开局")
	if run != null:
		t.eq(CountdownModule.of(run).carry_value, total, "从仓库按 uid 带的：价值自动算（%d）" % total)
		t.eq(CountdownModule.of(run).limit(), CountdownModule.limit_for(c.chapter, &"small", total), "倒计时按它罚")
	# 开局屏那一行
	var SetupScript = load("res://ui/game/setup_screen.gd")
	t.check(String(SetupScript.carry_text(c.chapter, &"small", 420)).contains("带入预算　420 / 600") and not String(SetupScript.carry_text(c.chapter, &"small", 420)).contains("超出"), "没超：绿字「带入预算 420 / 600」（180：不写「已带」）")
	var over_text: String = SetupScript.carry_text(c.chapter, &"small", 750)
	t.check(over_text.contains("超出 150") and over_text.contains("倒计时 −3") and over_text.contains("36 → 33"), "超了：说清超多少、扣几步（%s）" % over_text)
	t.eq(String(SetupScript.carry_text(c.prologue, &"", 999)), "", "序章没有预算：不显示")
	c.chapter = real_chapter
	Support.cleanup("countdown")


## 225：测试手搭一张有预算的章节（真章节已改 0）—— 章节 600，规模档 小 600 / 中 900 / 大 1200
static func _budget_chapter(real: ChapterDef) -> ChapterDef:
	var ch: ChapterDef = real.duplicate()
	ch.carry_budget = 600
	ch.map_source = real.map_source.duplicate()
	var cfg: Resource = real.map_source.generator_config.duplicate()
	ch.map_source.generator_config = cfg
	var scales: Array[MapScaleProfile] = []     # 新数组：复制出来的配置和真章节共用同一个 scales 数组，原地改会改到真章节
	for p in cfg.scales:
		var q: MapScaleProfile = p.duplicate()
		q.carry_budget = {&"small": 600, &"medium": 900, &"large": 1200}.get(q.id, 0)
		scales.append(q)
	cfg.scales = scales
	return ch


## CHK-1225-133 / 134：关门的提示只在刚关上那一刻出一次；半路多给的钟算进写出来的数
static func run_shut_once(t: TestCase) -> void:
	t.begin("倒计时 · 撤离点刚关上时提示一次：跨过那个数也提示，停在那个数上不重复，读档不重说；多给 6 点以后写的数跟着变")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var run := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small")
	run.pick_spawn(run.map.entry_ids[0])
	var cd := CountdownModule.of(run)
	var node := run.map.get_node(cd.closing_extract_id())
	var at := PaidExtracts.closes_at(node)
	var said := []
	cd.notice.connect(func(text: String) -> void: said.append(text))
	run.travel.clock.total = cd.limit() - at - 1
	cd.evaluate_status()
	t.eq([cd.extract_closed(node), said.size()], [false, 0], "差一点：没关，不说")
	run.travel.clock.total += 2
	cd.evaluate_status()
	t.eq([cd.extract_closed(node), said.size()], [true, 1], "一步花两点跨过去：关了，说一次")
	cd.evaluate_status()
	t.eq(said.size(), 1, "再看一眼不重说")
	var back := RunState.from_dict(run.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	var again := []
	var cd2 := CountdownModule.of(back)
	cd2.notice.connect(func(text: String) -> void: again.append(text))
	cd2.evaluate_status()
	t.eq([cd2.extract_closed(back.map.get_node(node.id)), again.size()], [true, 0], "读档回来还关着，不重说")
	# 清单 139：关了就不再开，多给多少时间都一样
	run.map.layout_meta[OldMapEvents.KEY] = {"clock": 3}
	run.loft = {"wound": 6}
	run.travel.appointment_refund_countdown += 2
	cd.evaluate_status()
	t.eq([cd.left() > at, cd.extract_closed(node), cd.closed_at(node, cd.left()), said.size()], [true, true, true, 1], "事件加时、夹层拨钟、返还：时间多了，门还关着，不重说")
	t.eq(cd.closes_between(cd.left(), at), -1, "已经关了：不再预告会关")
	t.eq([cd.set_extract_shut(false, &"event_fell_late"), cd.set_extract_shut(false, CountdownModule.SHUT_BY_CLOCK), cd.extract_closed(node)], [false, false, true], "不在名单里的、只许关的，都开不了")
	var late := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.check(CountdownModule.of(late).extract_closed(late.map.get_node(node.id)), "时间多出来以后存读：还关着")
	# 旧存档没有开关：照现在的倒计时补一次，不出提示
	for past in [true, false]:
		var fresh := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small")
		fresh.pick_spawn(fresh.map.entry_ids[0])
		fresh.travel.clock.total = cd.limit() - 3 - at - (0 if past else 1)
		var old := fresh.to_dict()
		var saved := (old["modules"] as Dictionary)["countdown"] as Dictionary
		t.check(saved.erase("extract_shut"), "新存档记着开关")
		var got := RunState.from_dict(old, c.chapter, c.items, c.enemies, c.sets)
		var hush := []
		CountdownModule.of(got).notice.connect(func(text: String) -> void: hush.append(text))
		CountdownModule.of(got).evaluate_status()
		t.eq([CountdownModule.of(got).extract_closed(got.map.get_node(node.id)), hush.size()], [past, 0], "旧存档：%s" % ("过了，关着" if past else "没到，开着"))
	# 多给 6 点：关门的时刻不变，写给玩家看的数要跟着变
	run = RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, kit.items, {}, [] as Array[StringName], null, [], null, {}, &"small")
	run.pick_spawn(run.map.entry_ids[0])
	cd = CountdownModule.of(run)
	node = run.map.get_node(cd.closing_extract_id())
	said.clear()
	cd.notice.connect(func(text: String) -> void: said.append(text))
	t.check(not cd.extract_closed(node), "新开一局、换一张图：开着")
	# 多给 6 点：关门的时刻不变，写给玩家看的数要跟着变
	run.travel.clock.total = cd.limit() - at - 2
	cd.evaluate_status()
	cd.hour_clock = 6
	t.eq([cd.left(), cd.extract_closed(node), cd.closing_at(node)], [at + 8, false, at + 6], "多 6 点，再走两点就关")
	t.check(NodeTooltip.text_for(run, run.chapter, node).contains(UiText.t("node.extract_closes_at") % [at + 6, 2]), "浮窗写的是真的剩几点")
	run.travel.clock.total += 2
	cd.evaluate_status()
	t.eq([cd.extract_closed(node), said.size()], [true, 1], "关了，也提示")
