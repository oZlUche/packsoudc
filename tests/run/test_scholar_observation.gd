extends RefCounted

const Observation := preload("res://core/run/roles/scholar_observation.gd")
const FINISHED := {"encounter": {}}


static func run_observation(t: TestCase) -> void:
	t.begin("学者调查 · 同图两个普通搜索点只结算一次")
	var map := MapGraph.new()
	var a := _site(map, 1)
	var b := _site(map, 2)
	var c := _site(map, 3)
	t.eq(Observation.record(map, a, FINISHED), 0, "打开未搜索不记")
	a.searches_done = 1
	t.eq(Observation.record(map, a, {"encounter": {"id": "enemy"}}), 0, "遭遇打断不记")
	a.detached = true
	t.eq(Observation.record(map, a, FINISHED), 0, "发掘不记")
	a.detached = false
	a.only_tags = ["ore"]
	t.eq(Observation.record(map, a, FINISHED), 0, "专搜不记")
	a.only_tags = []
	a.kind = SearchSession.KIND_CHEST
	t.eq(Observation.record(map, a, FINISHED), 0, "宝箱不记")
	a.kind = SearchSession.KIND_SEARCH
	t.check(not map.layout_meta.has(Observation.KEY), "拒绝路径没有留下记录")
	t.eq(Observation.record(map, a, FINISHED), 0, "第一次不发经验")
	t.eq(map.layout_meta[Observation.KEY], [1], "记录真实节点")
	t.eq(Observation.record(map, a, FINISHED), 0, "重搜不发经验")
	t.eq(map.layout_meta[Observation.KEY], [1], "重搜不加进度")
	b.searches_done = 1
	var another_map := MapGraph.new()
	_site(another_map, 2)
	t.eq(Observation.record(another_map, b, FINISHED), 0, "节点编号相同不跨图记")
	t.eq(Observation.record(map, b, FINISHED), 10, "第二个地点发一次经验")
	c.searches_done = 1
	t.eq(Observation.record(map, b, FINISHED), 0, "重复结算不给经验")
	t.eq(Observation.record(map, c, FINISHED), 0, "第三个地点不给经验")
	t.eq(map.layout_meta[Observation.KEY], [1, 2], "保存完成标记供已有存档流程使用")
	var restored := MapGraph.from_dict(JSON.parse_string(JSON.stringify(map.to_dict())))
	var restored_site := SearchSession.new(restored.get_node(3), null, null, null)
	t.eq(restored.layout_meta[Observation.KEY], [1, 2], "地图序列化保存进度")
	restored_site.searches_done = 1
	t.eq(Observation.record(restored, restored_site, FINISHED), 0, "读回后保持已结算")


static func _site(map: MapGraph, id: int) -> SearchSession:
	var node := MapNode.new()
	node.id = id
	node.type = &"search"
	map.add_node(node)
	return SearchSession.new(node, null, null, null)


static func run_search_callback(t: TestCase) -> void:
	t.begin("学者调查 · 搜索回调和经验账")
	var r := preload("res://tests/run/test_scav_move_01.gd")._run()
	r.character_id = &"scholar"
	r.chapter = r.chapter.duplicate()
	r.chapter.map_source = MapSource.new()
	r.board = GridInventory.new(Vector2i(9, 9), 0, true)
	var case_def := r.items.get_def(&"scholar_case")
	var record_def := r.items.get_def(&"scholar_record_board")
	t.check(case_def != null and record_def != null, "正式资源能从道具表读取")
	if case_def == null or record_def == null:
		r.dispose()
		return
	var case_item := ItemInstance.create(case_def)
	t.check(r.board.place(case_item, Vector2i.ZERO), "放入考察匣")
	var level := LevelModule.of(r)
	var before := level.xp
	_search(r, _site(r.map, 1001))
	t.check(not r.map.layout_meta.has(Observation.KEY), "匣内缺记录板不记")
	var record := ItemInstance.create(record_def)
	t.check(r.board.place(record, Vector2i.ZERO), "记录板放入匣内")
	t.eq(r.board.whole_in(record.uid), case_item.uid, "记录板完整归匣")
	_search(r, _site(r.map, 1002))
	t.eq(r.map.layout_meta.get(Observation.KEY, []), [1002], "第一处普通搜索记入")
	t.eq(level.xp, before, "第一处不发奖励")
	r = _reload(t, r, "第一次调查之后")
	if r == null:
		return
	level = LevelModule.of(r)
	t.eq(r.map.layout_meta.get(Observation.KEY, []), [1002], "局档保留第一处进度")
	t.eq(r.board.whole_in(record.uid), case_item.uid, "续玩后记录板仍完整归匣")
	_search(r, _site(r.map, 1003))
	t.eq(level.xp, before + 10.0 * level.mult(), "第二处正式回调计入基础经验")
	r = _reload(t, r, "发放经验之后")
	if r == null:
		return
	level = LevelModule.of(r)
	_search(r, _site(r.map, 1004))
	t.eq(level.xp, before + 10.0 * level.mult(), "第三处不重复发奖")
	r.dispose()


static func _search(r: RunState, session: SearchSession) -> void:
	r.travel.current_id = session.node.id
	session.rng = RandomNumberGenerator.new()
	session.rng.seed = 1
	session.items = r.items
	session.rules = SearchRules.new()
	session.node.content["search_max"] = 2
	session.node.content["search_curve"] = []
	session.given = [&"bandage"]
	RoleRun.of(r).search_opened(r, session)
	session.search()


static func _reload(t: TestCase, run: RunState, label: String) -> RunState:
	var path := "user://scholar_observation_test.json"
	var saved := RunSave.write(run, path)
	t.eq(saved, OK, label + "写入正式局档")
	var restored := RunSave.read(run.items, run.enemies, run.sets, path) if saved == OK else null
	t.check(restored != null, label + "读回正式局档")
	RunSave.remove(path)
	run.dispose()
	return restored
