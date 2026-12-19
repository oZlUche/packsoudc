## MOD-378 宿主接点。只存开关（"mod378" = {cfg}）；分列明细现算，不进存档；只读地面清单，不改归属、不加弹窗。
class_name Mod378Run
extends RefCounted

const KEY := "mod378"

const HOST_POINTS := [
	{"at": "core/run/storage_warning.gd describe", "use": "原句照调；Mod378Left 用同一份清单独立重建并逐字比对"},
	{"at": "core/run/modules/node_storage_module.gd dropped / restored / stored_at / to_dict / _load", "use": "只读：离开时那一批、回到时那一批、按点清单与存读"},
	{"at": "core/run/run_state.gd _leave_current / _keep_ground / _arrived_again", "use": "只读：离开与回访顺序；模块没装时 ground_kept 的 dropped 没人接（不出日志）"},
	{"at": "ui/game/map_screen.gd（离开点 / 回到点两句日志）", "use": "只读：正式接线与措辞归一线"},
	{"at": "save / load", "use": "Mod378Run.save / restore（开关）"},
]


static func save(cfg: Mod378Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod378Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod378Config.from({})
	return Mod378Config.from(m["cfg"])
