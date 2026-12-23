## PAGES-01 巡路员的五页纸：每图一页、按概率顶掉一则普通事件；收了就不再出现、战败也留着；五页齐了回营送一次挎包；
## 挎包每第四次走到新地方那一步不扣倒计时，连走预览和实际一致；丢了能重做
extends RefCounted

const FS := preload("res://tests/run/flow_support.gd")
const E := preload("res://tests/run/test_events_303.gd")
const PREFIX := "pages_01"


static func _flow() -> GameFlow:
	var c: TestSupport.Content = E._content()
	var f: GameFlow = FS.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	for id in LogPages.PAGES:
		f.meta.grant_unlock(StringName("main:%s" % id))
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	return f


static func _page_at(run: RunState) -> int:
	for id in run.map.node_ids():
		if LogPages.PAGES.values().has(StringName(String(run.map.get_node(id).content.get("event", "")))):
			return id
	return -1


static func _begin(f: GameFlow, chapter: StringName, p_seed: int) -> RunState:
	return f.begin(f.chapter_of(chapter), null, p_seed)


static func run_place(t: TestCase) -> void:
	t.begin("PAGES-01 每张主图约四分之一的局有一页，只有自己那页、只占普通事件点；教程没有；收过不再出现")
	var f := _flow()
	for chapter in LogPages.PAGES:
		if f.chapter_of(chapter) == null:
			continue     # 渡口还没进来
		var hits := 0
		var n := 24
		for s in range(1, n + 1):
			var run := _begin(f, chapter, s)
			if run == null:
				t.check(false, "%s 开得了局" % chapter)
				break
			var at := _page_at(run)
			if at < 0:
				continue
			hits += 1
			var node := run.map.get_node(at)
			t.eq(String(node.content["event"]), String(LogPages.PAGES[chapter]), "%s 种子 %d：是这张图的那页" % [chapter, s])
			t.eq(node.type, &"event", "在事件点上")
			t.eq(EventPlacer.used_counts(run.map).get(String(LogPages.PAGES[chapter])), 1, "只有一处")
		t.check(hits >= 1 and hits <= 13, "%s：%d 局里 %d 局有" % [chapter, n, hits])
		f.meta.set_flag(LogPages.PAGES[chapter])
		var again := 0
		for s in range(1, n + 1):
			again += int(_page_at(_begin(f, chapter, s)) >= 0)
		t.eq(again, 0, "%s 收过了：不再出现" % chapter)
	var tut := GameFlow.new(f.items, f.enemies, f.sets, MetaState.new(f.meta_rules))
	tut.chapters = f.chapters
	t.eq(LogPages.PAGES.keys().filter(func(id: StringName) -> bool: return tut.tutorial_chapters().has(f.chapter_of(id))).size(), 0, "表里没有教程章")
	FS.cleanup(PREFIX)


static func _with_page(f: GameFlow) -> RunState:
	for s in range(1, 60):
		var run := _begin(f, &"free_mode", s)
		if _page_at(run) >= 0:
			return run
	return null


## 把这一页挂到第一步能走到的点上，走进去
static func _enter_page(f: GameFlow) -> RunState:
	var run := _begin(f, &"free_mode", 7)
	f.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	var to: int = run.travel.available_moves()[0]
	var n := run.map.get_node(to)
	n.type = &"event"
	n.content = {"event": "event_page_ruins"}
	f.step_to(to)
	return run


static func run_keep(t: TestCase) -> void:
	t.begin("PAGES-01 收起来：立刻记进局外，战败也在；放回原处：不记；两项都不花东西；读档不重抽")
	var f := _flow()
	var run := _with_page(f)
	t.not_null(run, "找得到有页的局")
	var at := _page_at(run)
	f.save()
	var back := RunSave.from_text(FileAccess.get_file_as_string(f.save_path), f.items, f.enemies, f.sets) if FileAccess.file_exists(f.save_path) else null
	if back != null:
		t.eq(_page_at(back), at, "读档：还在同一个点")
	run = _enter_page(f)
	t.eq(run.events.pending_event().id, &"event_page_ruins", "弹出那一页")
	t.eq(run.events.pending_event().options.size(), 2, "两个选项")
	var clock := run.travel.clock.total
	var hp := run.vitality.current
	t.check(f.choose_event(1), "放回原处")
	t.check(not LogPages.found(f.meta, &"free_mode"), "放回去：没记")
	run = _enter_page(f)
	clock = run.travel.clock.total
	hp = run.vitality.current
	t.check(f.choose_event(0), "收起来")
	t.eq([run.travel.clock.total, run.vitality.current], [clock, hp], "不花倒计时和体力")
	t.check(LogPages.found(f.meta, &"free_mode"), "记下了")
	var saved := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	t.check(LogPages.found(saved, &"free_mode"), "局外存档里也有")
	t.check(run.fail(&"defeat"), "这一局打输了")
	f._flush()
	t.check(f.result != null and not f.result.is_extracted(), "按战败结算")
	t.check(LogPages.found(f.meta, &"free_mode"), "战败：那一页还在")
	FS.cleanup(PREFIX)


static func run_home(t: TestCase) -> void:
	t.begin("PAGES-01 五页齐了回营弹一次、送一只包上包架；第二次不再弹；差一页不弹；旧档从零开始")
	var f := _flow()
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.META, "一页没有：不弹")
	var ids := LogPages.PAGES.keys()
	for i in ids.size() - 1:
		f.meta.set_flag(LogPages.PAGES[ids[i]])
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.META, "差一页：不弹")
	f.meta.set_flag(LogPages.PAGES[ids[-1]])
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.EVENT, "齐了：弹回营那一则")
	t.eq((f.last_payload["def"] as EventDef).id, LogPages.HOME_EVENT, "是五页纸")
	t.eq(f.meta.rack.count_of(LogPages.SATCHEL), 0, "合上之前还没送")
	f.close_briefing()
	t.eq(f.screen, GameFlow.Screen.META, "合上回到营地")
	t.eq(f.meta.rack.count_of(LogPages.SATCHEL), 1, "包在包架上")
	t.check(f.camp_gift != null and f.camp_gift.def.id == LogPages.SATCHEL, "等着弹「获得」")
	f.show_meta()
	t.eq([f.screen, f.meta.rack.count_of(LogPages.SATCHEL)], [GameFlow.Screen.META, 1], "只送一次")
	var saved := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	t.eq([saved.rack.count_of(LogPages.SATCHEL), LogPages.home_due(saved)], [1, false], "存档里有包、不再送")

	t.check(not LogPages.lost(f.meta, f.items) and not f.remake_satchel(), "没丢不能重做")
	for inst in f.meta.rack.items():
		if inst.def.id == LogPages.SATCHEL:
			f.meta.rack.remove(inst.uid)
	f.meta.funds = 59
	t.check(LogPages.lost(f.meta, f.items) and not f.remake_satchel(), "59 金不够")
	t.eq(f.meta.funds, 59, "不够时不扣钱")
	f.meta.funds = 100
	t.check(f.remake_satchel(), "重做")
	t.eq([f.meta.funds, f.meta.rack.count_of(LogPages.SATCHEL)], [40, 1], "扣 60 金、包回来了")
	t.check(not f.remake_satchel(), "有一只就不能再做")
	var old := MetaState.from_dict({}, f.items, f.meta_rules)
	t.check(not LogPages.complete(old) and not LogPages.home_due(old) and not LogPages.lost(old, f.items), "没有记录的旧档：从零开始")
	FS.cleanup(PREFIX)


## 一条直线 0-1-2-…，每步 1 点
static func _line(n: int) -> MapTravel:
	var g := MapGraph.new()
	for i in n:
		var node := MapNode.new()
		node.id = i
		node.type = &"battle"
		g.add_node(node)
	for i in n - 1:
		g.connect_nodes(i, i + 1)
	var tr_ := MapTravel.new(g, ActionClock.new())
	tr_.start_at(0)
	return tr_


static func run_steps(t: TestCase) -> void:
	t.begin("PAGES-01 挎包：第四次走到新地方不扣；回头路不加不清；传送不算；和「熟门熟路」不抢同一步；存读接得上")
	var tr_ := _line(12)
	tr_.new_place_every = 4
	t.eq(tr_.new_places_left(), 4, "还差 4 处")
	for i in range(1, 4):
		t.check(tr_.step_to(i), "走到 %d" % i)
		t.eq([tr_.last_cost, tr_.new_places_left()], [1, 4 - i], "照扣，还差 %d" % (4 - i))
	tr_.step_to(2)
	t.eq([tr_.last_cost, tr_.new_places_left()], [1, 1], "走回头路：照扣、次数不动")
	tr_.step_to(3)
	var intent := MapNavigator.resolve_step(tr_.graph, 3, 4)
	t.eq(tr_.cost_of(intent), 0, "预览：下一处新地方不扣")
	t.eq(tr_.cost_of(MapNavigator.resolve_step(tr_.graph, 3, 2)), 1, "预览：回头路照扣")
	t.eq(tr_.cost_of(MoveIntent.teleport(3, 9, 1)), 1, "传送不算")
	var re := MapTravel.from_dict(JSON.parse_string(JSON.stringify(tr_.to_dict())), tr_.graph)
	re.new_place_every = 4
	t.eq([re.new_places_left(), re.cost_of(intent)], [1, 0], "读档：次数接得上")
	var paid := tr_.paid_steps
	tr_.step_to(4)
	t.eq([tr_.last_cost, tr_.new_places_left(), tr_.paid_steps], [0, 4, paid], "这一步没扣，从头数，别的计数不动")
	var both := _line(12)
	both.new_place_every = 4
	both.free_step_every = 3
	var costs: Array[int] = []
	for i in range(1, 9):
		both.step_to(i)
		costs.append(both.last_cost)
	t.eq(costs, [1, 1, 1, 0, 0, 1, 1, 0] as Array[int], "两样都有：挤到同一步时各免一步")
	var none := _line(6)
	for i in range(1, 6):
		none.step_to(i)
		t.eq(none.last_cost, 1, "没带：每步照扣")
	t.eq([none.new_places, none.new_places_left(), none.to_dict().has("new_places")], [0, 0, false], "没带不数、不写存档")


static func run_carried(t: TestCase) -> void:
	t.begin("PAGES-01 带在棋盘上才有；两只不叠加；一次走多步的预览和真走一样；悬浮窗写得出来")
	var f := _flow()
	var run := _begin(f, &"free_mode", 7)
	f.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	t.eq(run.travel.new_place_every, 0, "没带")
	var def := f.items.get_def(LogPages.SATCHEL)
	t.eq([def.is_bag, def.cell_count(), def.rarity, def.is_unique()], [true, 6, 3, true], "2×3 的史诗包，每档一只、不能卖")
	t.check(not f.items.ids().has(LogPages.SATCHEL), "不进随机来源")
	run.board.clear()
	var a := ItemInstance.create(def, 0)
	t.check(run.board.place(a, Vector2i.ZERO, 0), "摆得下")
	t.eq(run.travel.new_place_every, 4, "带上了")
	t.check(run.board.place(ItemInstance.create(def, 0), Vector2i(2, 0), 0), "再来一只")
	t.eq(run.travel.new_place_every, 4, "两只还是每第四次")
	t.check(ItemTooltip.bag_field_lines(def).any(func(l: String) -> bool: return l.contains("4") and l.contains("倒计时")), "悬浮窗写着规则")
	var path := _walk_path(run, 6)
	var intents: Array[MoveIntent] = []
	var from := run.travel.current_id
	for id in path:
		intents.append(MapNavigator.resolve_step(run.map, from, id))
		from = id
	var plan: Dictionary = ActionPreview._preview(run, intents, path)
	var before := run.travel.clock.total
	var free := 0
	run.travel.on_node_event = func(n: MapNode) -> void: n.state = MapNode.State.VISITED
	run.travel.arrival_gate = Callable()
	for id in path:
		run.travel.step_to(id)
		free += int(run.travel.last_cost == 0)
	t.eq(path.size(), 6, "有六步可走")
	t.eq(int(plan[ActionPreview.ACTIONS]), run.travel.clock.total - before, "预览的总数和真走的一样")
	t.eq(free, 1, "六步里免了一步")
	run.board.remove(a.uid)
	run.board.clear()
	t.eq(run.travel.new_place_every, 0, "放下就没有了")
	FS.cleanup(PREFIX)


## 从现在站的点往外找一条 [param n] 步、不重复的路
static func _walk_path(run: RunState, n: int) -> Array[int]:
	var stack: Array = [[run.travel.current_id]]
	while not stack.is_empty():
		var p: Array = stack.pop_back()
		if p.size() == n + 1:
			var out: Array[int] = []
			out.assign(p.slice(1))
			return out
		for id in MapNavigator.available_moves(run.map, p[-1]):
			var step := MapNavigator.resolve_step(run.map, p[-1], id)
			if not p.has(id) and step != null and step.kind == MoveIntent.STEP and run.map.get_node(id).type not in [&"core", &"extract"]:
				stack.append(p + [id])
	return []


static func run_journal(t: TestCase) -> void:
	t.begin("PAGES-01 图鉴的日志页：没收过只有地图名，收过写正文；五页与回营都有英文")
	var f := _flow()
	f.meta.set_flag(&"event_page_ridge")
	var rows: Array = preload("res://ui/widgets/log_pages_view.gd").rows(f)
	for row in rows:
		t.eq(String(row[1]) != "", String(row[0]) == "雷鸣山径", "%s" % row[0])
	for eid in LogPages.PAGES.values() + [LogPages.HOME_EVENT]:
		var def: EventDef = f.event_defs.get(eid, null)
		t.check(def != null and def.titles.has("en") and def.texts.has("en") and def.options.all(func(o: EventOption) -> bool: return o.labels.has("en")), "%s 中英文齐" % eid)
	FS.cleanup(PREFIX)
