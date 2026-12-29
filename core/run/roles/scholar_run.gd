## 学者现场记录首段：接已有的普通搜索完成回调。
extends RoleRun

const Observation := preload("res://core/run/roles/scholar_observation.gd")
const CASE := &"scholar_case"
const RECORD_BOARD := &"scholar_record_board"
const UNLOCK := &"scholar_field_observation"


func unlocked(flow: GameFlow) -> bool:
	return flow.meta != null and (flow.meta.has_unlock(UNLOCK) or flow.meta.flag(UNLOCK) > 0)


func search_opened(run: RunState, session: SearchSession) -> void:
	if session.kind == SearchSession.KIND_SEARCH and not session.detached:
		session.role_owner = weakref(run)


func searched(run: RunState, session: SearchSession, result: Dictionary) -> void:
	# 首段仅处理生成图的双地点回退。预设教学与试用台需要自己的正式接线。
	if run.chapter == null or run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.RANDOM:
		return
	if run.current_node() != session.node or not _has_record_board(run.board):
		return
	var level := LevelModule.of(run)
	if level == null or level.paused or not run.xp_allowed(&"event"):
		return
	var before: int = run.map.layout_meta.get(Observation.KEY, []).size()
	var award := Observation.record(run.map, session, result)
	var count: int = run.map.layout_meta.get(Observation.KEY, []).size()
	if count == before:
		return
	if award > 0:
		var gained := level.gain(award, &"event", "scholar_observation")
		session.result_notice = UiText.pick({
			"zh": "调查完成，获得 %s 经验",
			"en": "Survey complete. Gained %s XP.",
		}) % String.num(gained, 2)
	else:
		session.result_notice = UiText.pick({
			"zh": "已调查 %d/%d 处",
			"en": "Sites surveyed: %d/%d",
		}) % [count, Observation.REQUIRED]


static func _has_record_board(board: GridInventory) -> bool:
	if board == null:
		return false
	for item: ItemInstance in board.items():
		if item.def.id != RECORD_BOARD:
			continue
		var case_item := board.get_item(board.whole_in(item.uid))
		if case_item != null and case_item.def.id == CASE:
			return true
	return false
