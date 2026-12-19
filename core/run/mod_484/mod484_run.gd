## MOD-484 宿主接点。只存开关（"mod484" = {cfg}）；对照现算，不进存档；只读，不改宿主，固定增益为空，不重做增益聚合或套装通知。
class_name Mod484Run
extends RefCounted

const KEY := "mod484"

const HOST_POINTS := [
	{"at": "core/sets/set_tracker.gd item_effects_in_scope", "use": "棋盘上每件按 UID 升序取定义自带的该作用域效果（地上不算）"},
	{"at": "core/sets/set_tracker.gd set_effects_in_scope / _active_tiers_all", "use": "在场套装按编号排序、档位按表序、档内按效果顺序"},
	{"at": "core/sets/set_tracker.gd effects_in_scope", "use": "先物品自带、后套装解锁"},
	{"at": "core/run/run_state.gd _loot_context", "use": "每次新建 LootContext，依次施加追踪器的掉落效果"},
	{"at": "save / load", "use": "Mod484Run.save / restore（开关）"},
]


static func save(cfg: Mod484Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod484Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod484Config.from({})
	return Mod484Config.from(m["cfg"])
