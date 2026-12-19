## MOD-566 宿主接点。只存开关（"mod566" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod566Run
extends RefCounted

const KEY := "mod566"

const HOST_POINTS := [
	{"at": "core/run/modules/countdown_module.gd closing_extract_id", "use": "按 node_ids 顺序返回第一个带 closes_at 的节点（不看类型）；没有 -1"},
	{"at": "core/run/modules/countdown_module.gd extract_closed", "use": "逐点：未暂停、有倒计时、closes_at >= 0、left() <= closes_at 就算关；不看章节 closing_extract"},
	{"at": "core/run/modules/countdown_module.gd pause_changed / install", "use": "未暂停、章节 closing_extract 开、图上找不到带 closes_at 的点时 PaidExtracts.mark_closing(map, limit())"},
	{"at": "core/run/run_state.gd set_module_enabled", "use": "关模块 = paused 并记下暂停时的行动点；恢复后暂停期间的行动点不算进倒计时"},
	{"at": "ui/game/map_screen.gd _refresh_countdown", "use": "地图屏只给 closing_extract_id 那一个点挂标记：{id, closed, left - at, at}；没有则清空"},
	{"at": "core/run/node_tooltip.gd _countdown_line", "use": "逐点：带 closes_at 且有倒计时就写已关闭 / 剩 N 时关闭"},
	{"at": "core/run/game_flow.gd _reopen_entry", "use": "站在撤离点上且钩子说没关，才重开撤离事件"},
	{"at": "core/run/run_state.gd try_extract", "use": "CountdownModule.extract_closed 为真就拒；再付费、转撤离结算"},
	{"at": "save / load", "use": "Mod566Run.save / restore（开关）"},
]


static func save(cfg: Mod566Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod566Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod566Config.from({})
	return Mod566Config.from(m["cfg"])
