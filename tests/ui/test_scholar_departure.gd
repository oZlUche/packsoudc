extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Entry := preload("res://tests/ui/test_role_actions_01.gd")
const Scholar := preload("res://core/run/roles/scholar_run.gd")
const SLOT := "scholar_departure_test"


static func frame_loan_kit(t: TestCase, root: Window) -> void:
	t.begin("学者借件 · 正式出征与撤离")
	Support.cleanup(SLOT)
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
