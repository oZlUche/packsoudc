## 角色牌的层数和配发的包，各角色的文件共用。规则本身在 core/run/roles/（报告 478）
extends RefCounted


static func rank(run: RunState, key: String) -> int:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return 0
	var id := StringName("card_%s_%s" % [run.character_id, key])
	if run.active_faith_id() != &"" and (lv.rules().is_qual(id) or lv.rules().card(id).has("after")):
		return 0
	return lv.count_of(id)


static func bag(run: RunState, id: StringName) -> ItemInstance:
	for it: ItemInstance in run.board.bags():
		if it.is_pinned() and it.def.id == id:
			return it
	return null
