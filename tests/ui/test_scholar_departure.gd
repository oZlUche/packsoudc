extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Entry := preload("res://tests/ui/test_role_actions_01.gd")
const Scholar := preload("res://core/run/roles/scholar_run.gd")
const SLOT := "scholar_departure_test"


static func frame_loan_kit(t: TestCase, root: Window) -> void:
	t.begin("学者借件 · 正式出征与撤离")
	Support.cleanup(SLOT)
	UiText.lang = "zh"
	var game: Variant = Setup._game(root, SLOT, false)
	_play(t, game)
	game.free()
	Support.cleanup(SLOT)


static func _play(t: TestCase, game: Variant) -> void:
	var flow: GameFlow = game.flow
	var character := flow.character_of(&"scholar")
	t.check(character != null, "内容目录加载学者")
	if character == null:
		return
	var role := RoleRun.by_id(&"scholar")
	t.check(not role.unlocked(flow), "新档未达教学解锁条件")
	# 首段测试注入完成标记；教学尚未正式发放这个标记。
	flow.meta.grant_unlock(Scholar.UNLOCK)
	t.check(role.unlocked(flow), "有标记后学者可用")
	var reason := Entry.prepare(t, game, &"scholar")
	t.eq(reason, "", "从角色选择正式出征")
	if not reason.is_empty():
		return
	var run := flow.run
	var case_item: ItemInstance
	var record: ItemInstance
	for item: ItemInstance in run.board.items():
		if item.def.id == Scholar.CASE:
			case_item = item
		if item.def.id == Scholar.RECORD_BOARD:
			record = item
	t.check(case_item != null and record != null, "开局发匣与记录板")
	if case_item == null or record == null:
		return
	t.eq(run.board.whole_in(record.uid), case_item.uid, "记录板完整在考察匣内")
	t.check(case_item.state.get("role_loan", false) and record.state.get("role_loan", false), "两件均标为出征借件")
	if not _survey(t, game):
		return
	var own := ItemInstance.create(run.items.get_def(&"bandage"))
	t.check(run.board.try_add(own), "能装入玩家自有道具")
	var exit: MapNode
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if NodeEvents.effective_type(node) == &"extract" and run.events.extract_fee(node) == 0:
			exit = node
			break
	t.check(exit != null, "本局有免费撤离点")
	if exit == null:
		return
	run.travel.current_id = exit.id
	var screen: Variant = game.base()
	t.check(screen.extract() and screen.confirm_extract(), "正式撤离确认")
	if flow.result == null:
		t.check(false, "生成撤离结算")
		return
	t.eq(flow.result.carried.map(func(item: ItemInstance) -> StringName: return item.def.id), [&"bandage"], "仅自有道具带回")

## 定向定位到真实节点，搜索和关闭都走正式界面。
static func _survey(t: TestCase, game: Variant) -> bool:
	var flow: GameFlow = game.flow
	var run := flow.run
	var sites: Array[MapNode] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if NodeEvents.effective_type(node) == &"search" and not ResourceNodes.is_resource(node) and not PuzzleSpot.waiting(node):
			sites.append(node)
		if sites.size() == 2:
			break
	t.eq(sites.size(), 2, "本局有两处普通调查点")
	if sites.size() != 2:
		return false
	var level := LevelModule.of(run)
	var xp_before := level.xp
	for i in sites.size():
		var site := sites[i]
		site.content["search_curve"] = [0.0]
		run.travel.current_id = site.id
		run.events.handle(site)
		flow._flush()
		if flow.screen != GameFlow.Screen.EVENT or not flow.choose_event(0) or flow.screen != GameFlow.Screen.SEARCH:
			t.check(false, "正式搜索选项进入收获屏")
			return false
		var search: GameScreen = game.overlay()
		var got := String.num(10.0 * level.mult(), 2)
		var expected := "已调查 1/2 处" if i == 0 else "调查完成，获得 %s 经验" % got
		t.eq(search.notice_layer().current_text(), expected, "收获屏显示本次观察结果")
		t.eq(run.events.current_search.result_notice, "", "同一条反馈只交给界面一次")
		t.eq(level.xp, xp_before if i == 0 else xp_before + 10.0 * level.mult(), "首次只记进度，第二次结算")
		t.check(flow.close_search(), "关闭搜索屏")
		var options := run.events.pending_event()
		if flow.screen != GameFlow.Screen.EVENT or options == null or not flow.choose_event(options.options.size() - 1):
			t.check(false, "离开调查点")
			return false
		if flow.screen == GameFlow.Screen.LOOT:
			flow.discard_loot()
	return true


static func frame_lesson(t: TestCase, root: Window) -> void:
	t.begin("学者教学 · 从出征走到调查并永久解锁")
	const LESSON_SLOT := "scholar_lesson_test"
	var game: Variant = Setup._game(root, LESSON_SLOT, false)
	var flow: GameFlow = game.flow
	var chapter := flow.chapter_of(&"scholar_lesson")
	t.check(chapter != null and chapter not in flow.available_chapters(), "序章二后未从魔法废墟撤离时不列教学")
	# 准备既有的正式撤离计数，保留学者解锁由教学真实写入。
	flow.meta.chapter_extractions["free_mode"] = 1
	flow.show_meta()
	flow.new_run()
	if _lesson(t, game, LESSON_SLOT, false):
		game.flow.finish_result()
		game.flow.new_run()
		_lesson(t, game, LESSON_SLOT, true)
	game.free()
	Support.cleanup(LESSON_SLOT)


static func _lesson(t: TestCase, game: Variant, prefix: String, submit: bool) -> bool:
	var flow: GameFlow = game.flow
	var role := RoleRun.by_id(&"scholar")
	var scholar := flow.character_of(&"scholar")
	t.check(not role.unlocked(flow), "完成序章二尚未解锁学者")
	var chapter := flow.chapter_of(&"scholar_lesson")
	t.check(chapter != null and chapter in flow.available_chapters(), "出征列表开放调查教学")
	if chapter == null or not chapter in flow.available_chapters():
		return false
	var setup: Variant = game.base()
	setup.choose_chapter(setup._chapters.find(chapter))
	setup.choose_preset(-1)
	setup.show_page(2)
	t.check(Support.depart(setup), "从正常选图界面出征")
	if flow.run == null:
		return false
	var map: Variant = game.base()
	if map.revealing():
		map.finish_reveal()
	if map.rules_open():
		map.close_rules()
	t.check(map.step(1), "沿地图道路到调查点")
	t.eq(flow.run.events.pending_event().id if flow.run.events.pending_event() != null else &"", &"scholar_lesson_intro", "先出现学者介绍")
	t.check(not role.unlocked(flow), "只是抵达和读介绍不会解锁")
	if flow.screen != GameFlow.Screen.EVENT:
		return false
	if submit:
		t.check(flow.choose_event(0) and flow.screen == GameFlow.Screen.SEARCH, "点击调查进入搜索收获屏")
		var session := flow.run.events.current_search
		if session == null:
			return false
		t.check(session.encounter.is_empty() and session.haul_box.items().is_empty(), "调查不遇敌且无可带走的物品")
		t.check(not role.unlocked(flow), "提交记录前无局外旗标")
		t.check(flow.close_search(), "关闭收获页出现提交记录选项")
		t.eq(flow.run.events.pending_event().id if flow.run.events.pending_event() != null else &"", &"scholar_lesson_done", "调查完成事件")
		if flow.screen != GameFlow.Screen.EVENT:
			return false
		var blocker := "user://%s-blocker" % prefix
		var file := FileAccess.open(blocker, FileAccess.WRITE)
		t.check(file != null, "故障注入使用临时文件")
		if file == null:
			return false
		file.close()
		var normal_path := flow.meta_path
		flow.meta_path = blocker.path_join("meta.json")
		var event: Variant = game.overlay()
		t.check(not event.choose(0), "写档失败不会确认提交")
		flow.meta_path = normal_path
		DirAccess.remove_absolute(blocker)
		t.check(not role.unlocked(flow), "失败后内存仍未解锁")
		t.check(flow.screen == GameFlow.Screen.EVENT and flow.run.events.pending_event() != null
			and flow.run.events.pending_event().id == &"scholar_lesson_done", "仍保留同一提交事件")
		t.check(not event.notice_layer().current_text().is_empty(), "提交页提示保存失败")
		var unchanged := MetaSave.read(flow.items, normal_path)
		t.check(unchanged != null and unchanged.flag(Scholar.UNLOCK) == 0, "原局外档可读且资格未变")
		t.check(event.choose(0), "恢复目标路径后同一页可重试")
		t.check(role.unlocked(flow), "正式事件授予学者使用资格")
		var restored := MetaSave.read(flow.items, Support.paths(prefix)["meta"])
		t.check(restored != null and restored.flag(Scholar.UNLOCK) == 1, "资格随事件写入局外档")
		t.check(scholar in flow.characters_for(flow.chapter_of(&"free_mode")), "自由模式角色列表出现学者")
	else:
		t.check(flow.choose_event(1), "读完介绍可以离开")
		t.check(not role.unlocked(flow), "未调查不会解锁")
	if flow.screen != GameFlow.Screen.MAP:
		t.check(false, "交完记录回到地图")
		return false
	map = game.base()
	t.check(map.step(2), "沿道路到撤离点")
	var before := [flow.meta.runs, flow.meta.commissions.formal_extractions, flow.meta.insight, flow.meta.funds]
	t.check(map.extract() and map.confirm_extract(), "走正式撤离结算")
	t.check(flow.result != null and flow.result.is_extracted(), "教学保留撤离结果")
	t.eq([flow.meta.runs, flow.meta.commissions.formal_extractions, flow.meta.insight, flow.meta.funds], before, "教学没有正式出征、撤离或奖励进度")
	var after := MetaSave.read(flow.items, Support.paths(prefix)["meta"])
	t.check(after != null, "撤离后局外档可读")
	if after != null:
		t.eq([after.runs, after.commissions.formal_extractions, after.insight, after.funds], before, "普通进度未写入存档")
		t.eq(after.flag(Scholar.UNLOCK), int(submit), "只有提交记录的路线写入资格")
	return flow.result != null and flow.result.is_extracted()
