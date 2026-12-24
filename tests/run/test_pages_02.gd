## PAGES-02 巡路员的后两页：没收到挎包时不出现、图鉴不提；收到后林海、船骸各一页；两页都有了回营一次，挎包改成每第三次，
## 带着的、重做的、旧存档里的都是；没资格时事件逐种子不变
extends RefCounted

const P1 := preload("res://tests/run/test_pages_01.gd")
const FS := preload("res://tests/run/flow_support.gd")
const View := preload("res://ui/widgets/log_pages_view.gd")


## 船骸（MAP07-A）没进来时，借林海的图顶一张
static func _flow() -> GameFlow:
	var f := P1._flow()
	if f.chapter_of(&"stranded_hulk") == null:
		var hulk: ChapterDef = f.chapter_of(&"tangled_wood").duplicate()
		hulk.id = &"stranded_hulk"
		hulk.display_name = "搁浅船骸"
		f.chapters.append(hulk)
	for id in LogPages.LATER:
		f.meta.grant_unlock(StringName("main:%s" % id))
	return f


static func _page_at(run: RunState) -> int:
	for id in run.map.node_ids():
		if LogPages.LATER.values().has(StringName(String(run.map.get_node(id).content.get("event", "")))):
			return id
	return -1


static func _events(run: RunState) -> Dictionary:
	var out := {}
	for id in run.map.node_ids():
		out[id] = String(run.map.get_node(id).content.get("event", ""))
	return out


static func run_place(t: TestCase) -> void:
	t.begin("PAGES-02 没收到挎包：两页不出现；收到后约四成的局有，只顶掉一则普通事件，别的点不变；收过不再出现")
	var f := _flow()
	f.meta.set_flag(BorrowedUmbrella.CLOSED)     # 借伞那一则也挑普通事件点：日志占了它要的点，它就换一个，和这里要看的无关
	for chapter: StringName in LogPages.LATER:
		var page := String(LogPages.page_of(chapter))
		var n := 24
		var plain := []
		var early := 0
		f.meta.flags.erase(String(LogPages.GIVEN))
		for s in range(1, n + 1):
			var run := P1._begin(f, chapter, s)
			early += int(_page_at(run) >= 0)
			plain.append(_events(run))
		t.eq(early, 0, "%s 没收到挎包：不出现" % chapter)
		f.meta.set_flag(LogPages.GIVEN)
		var hits := 0
		for s in range(1, n + 1):
			var run := P1._begin(f, chapter, s)
			var at := _page_at(run)
			var now := _events(run)
			if at >= 0:
				hits += 1
				t.eq([now[at], run.map.get_node(at).type], [page, &"event"], "种子 %d：这张图自己的那页，在事件点上" % s)
				now[at] = plain[s - 1][at]
			t.eq(now, plain[s - 1], "种子 %d：别的事件不变" % s)
		t.check(hits >= 4 and hits <= 16, "%s：%d 局里 %d 局有" % [chapter, n, hits])
		f.meta.set_flag(StringName(page))
		var again := 0
		for s in range(1, n + 1):
			again += int(_page_at(P1._begin(f, chapter, s)) >= 0)
		t.eq(again, 0, "%s 收过了：不再出现" % chapter)
	FS.cleanup(P1.PREFIX)


static func run_keep(t: TestCase) -> void:
	t.begin("PAGES-02 两页各放回一次、各捡一次；战败也留着")
	var f := _flow()
	f.meta.set_flag(LogPages.GIVEN)
	for chapter: StringName in LogPages.LATER:
		for keep in [false, true]:
			var run := P1._begin(f, chapter, 7)
			f.pick_spawn(run.map.entry_ids[0])
			var lv := LevelModule.of(run)
			while lv != null and lv.pending() > 0:
				lv.pick(0)
			var to: int = run.travel.available_moves()[0]
			var node := run.map.get_node(to)
			node.type = &"event"
			node.content = {"event": String(LogPages.page_of(chapter))}
			f.step_to(to)
			t.eq(run.events.pending_event().id, LogPages.page_of(chapter), "弹出那一页")
			t.check(f.choose_event(0 if keep else 1), "收起来" if keep else "放回原处")
			t.eq(LogPages.found(f.meta, chapter), keep, "%s：%s" % [chapter, "记下了" if keep else "没记"])
			run.fail(&"defeat")
			f._flush()
			t.eq(LogPages.found(f.meta, chapter), keep, "战败以后一样")
	t.check(LogPages.found(MetaSave.read(f.items, f.meta_path, f.meta_rules), &"stranded_hulk"), "局外存档里也有")
	FS.cleanup(P1.PREFIX)


static func run_home(t: TestCase) -> void:
	t.begin("PAGES-02 两页都有了回营弹一次；挎包变成每第三次，带着的、重做的、旧存档的都是")
	var f := _flow()
	for id in LogPages.PAGES:
		f.meta.set_flag(LogPages.PAGES[id])
	f.meta.set_flag(&"event_page_wood")
	f.meta.set_flag(&"event_page_hulk")
	f.show_meta()
	t.eq((f.last_payload["def"] as EventDef).id, LogPages.HOME_EVENT, "没送过包：先弹五页纸")
	f.close_briefing()
	var bag: ItemDef = f.items.get_def(LogPages.SATCHEL)
	t.eq(LogPages.every_of(bag, f.meta), 4, "变好之前每第四次")
	f.meta.flags.erase("event_page_hulk")
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.META, "差一页：不弹")
	f.meta.set_flag(&"event_page_hulk")
	f.show_meta()
	t.check(f.screen == GameFlow.Screen.EVENT and (f.last_payload["def"] as EventDef).id == LogPages.LATER_HOME_EVENT, "齐了：弹后两页")
	f.close_briefing()
	t.eq([f.screen, LogPages.every_of(bag, f.meta), f.meta.rack.count_of(LogPages.SATCHEL)], [GameFlow.Screen.META, 3, 1], "回到营地，每第三次，没有多送一只")
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.META, "只弹一次")
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules)
	t.eq(LogPages.every_of(bag, f.meta), 3, "存读以后还是")
	for inst in f.meta.rack.items():
		if inst.def.id == LogPages.SATCHEL:
			f.meta.rack.remove(inst.uid)
	f.meta.funds = 100
	t.check(f.remake_satchel(), "弄丢重做")
	# 重做的那只带进局里
	var again: ItemInstance = f.meta.rack.items().filter(func(i: ItemInstance) -> bool: return i.def.id == LogPages.SATCHEL)[0]
	var run := P1._begin(f, &"free_mode", 7)
	f.pick_spawn(run.map.entry_ids[0])
	run.board.clear()
	run.board.place(ItemInstance.create(again.def, 0), Vector2i.ZERO, 0)
	t.eq([run.travel.new_place_every, run.travel.new_places_left()], [3, 3], "每第三次，地图上还差 3 处")
	run.travel.arrival_gate = Callable()
	run.travel.on_node_event = func(n: MapNode) -> void: n.state = MapNode.State.VISITED
	var path := P1._walk_path(run, 3)
	var costs := []
	for id in path:
		costs.append(run.travel.last_cost if run.travel.step_to(id) else -1)
	t.check(costs[0] > 0 and costs[1] > 0 and costs[2] == 0, "第三处新地方不扣 %s" % [costs])
	f.save()
	var back := RunSave.from_text(FileAccess.get_file_as_string(f.save_path), f.items, f.enemies, f.sets)
	f._adopt(back)
	t.eq(back.travel.new_place_every, 3, "读档接着玩还是每第三次")
	ItemTooltip.new_place_probe = func(d: ItemDef) -> int: return LogPages.every_of(d, f.meta)
	t.check(ItemTooltip.bag_field_lines(bag)[0].contains("3"), "悬浮窗写每第 3 次")
	ItemTooltip.new_place_probe = Callable()
	FS.cleanup(P1.PREFIX)


static func run_journal(t: TestCase) -> void:
	t.begin("PAGES-02 图鉴：没收到挎包只有五行，收到后七行；没有的图不列；三则都有英文")
	var f := _flow()
	t.eq(View.rows(f).size(), 5, "五行")
	f.meta.set_flag(LogPages.GIVEN)
	f.meta.set_flag(&"event_page_wood")
	var rows: Array = View.rows(f)
	t.eq(rows.size(), 7, "七行")
	t.check(String(rows[5][1]).contains("路标") and rows[6][1] == "", "林海写正文，船骸只有图名")
	f.chapters = f.chapters.filter(func(c: ChapterDef) -> bool: return c.id != &"stranded_hulk")
	t.eq(View.rows(f).size(), 6, "还没有的图不列")
	for eid: StringName in LogPages.LATER.values() + [LogPages.LATER_HOME_EVENT]:
		var def: EventDef = f.event_defs.get(eid, null)
		t.check(def != null and def.titles.has("en") and def.texts.has("en") and def.options.all(func(o: EventOption) -> bool: return o.labels.has("en")), "%s 中英文齐" % eid)
	FS.cleanup(P1.PREFIX)
