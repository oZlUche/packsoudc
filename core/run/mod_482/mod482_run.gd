## MOD-482 宿主接点。只存开关（"mod482" = {cfg}）；对照现算，不进存档；只读，不改宿主，只核棋盘追踪，不做战斗编译。
class_name Mod482Run
extends RefCounted

const KEY := "mod482"

const HOST_POINTS := [
	{"at": "core/sets/set_tracker.gd bind / recount", "use": "换盘断旧接新并立刻重数；只数棋盘、跳过作包用的；件数不变不发通知"},
	{"at": "core/sets/set_tracker.gd progress_of / count_of", "use": "件数、下一档、是否激活"},
	{"at": "core/sets/item_set_def.gd active_tiers / next_threshold", "use": "档位不必有序"},
	{"at": "core/inventory/item_container.gd begin_batch / end_batch", "use": "批量中途不发 changed，末尾发一次"},
	{"at": "save / load", "use": "Mod482Run.save / restore（开关）"},
]


static func save(cfg: Mod482Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod482Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod482Config.from({})
	return Mod482Config.from(m["cfg"])
