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
