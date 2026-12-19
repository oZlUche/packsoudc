## MOD-555 宿主接点。只存开关（"mod555" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod555Run
extends RefCounted

const KEY := "mod555"

const HOST_POINTS := [
	{"at": "ui/map_editor/map_editor.gd toggle_entry", "use": "已是入口：移出 entry_ids，类型是 spawn 的改 battle（不还原原类型）；不是入口：加进 entry_ids 并排序，类型改 spawn"},
	{"at": "ui/map_editor/map_editor.gd set_node_type", "use": "只改类型，不动 entry_ids"},
	{"at": "ui/map_editor/map_editor.gd clear_routes", "use": "routes 清空；路线的复制、删除、改 entry_id 没有编辑器动作"},
	{"at": "ui/map_editor/map_editor.gd validation", "use": "阻断 = MapGenerator.validate_common（entries 等）；建议 = 形态生成器 validate 里阻断没有的（含 spawn：入口不是 spawn / spawn 不是入口）"},
	{"at": "core/map/map_source.gd _resolve_preset", "use": "预设只问 validate_common，不过就拒（push_error）；形态规矩不问"},
	{"at": "core/run/run_state.gd pick_spawn", "use": "只认 entry_ids（不看类型）；map.demote_entries：别的入口变 search、路线只留 entry_id 等于它的；travel.start_at"},
	{"at": "ui/game/map_screen.gd pick_spawn / _on_node_hovered / _route_index_of_entry", "use": "挑定后与挑选阶段悬停时 bold_route = 第一条 entry_id 等于它的路线下标；游戏地图不描路线（show_routes 缺省关），路线卡 SHOW_ROUTES 为 false"},
	{"at": "save / load", "use": "Mod555Run.save / restore（开关）"},
]


static func save(cfg: Mod555Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod555Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod555Config.from({})
	return Mod555Config.from(m["cfg"])
