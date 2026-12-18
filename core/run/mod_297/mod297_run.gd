## MOD-297 宿主接点。只存开关（"mod297" = {cfg}）；生成时定的敌人原样在节点 content 里，跟存档走；明细现算，不进存档、不写节点。
class_name Mod297Run
extends RefCounted

const KEY := "mod297"

const HOST_POINTS := [
	{"at": "core/enemies/strength_rule.gd wanted / exploration_bonus", "use": "只读：原始档位与探索加档"},
	{"at": "core/enemies/enemy_placer.gd wanted_strength / candidates / pick / place_one / fill / depths_of", "use": "只读照用：挑人一行不改；接线时开发面板调 Mod297Pick.explain / node_view"},
	{"at": "core/run/node_events.gd _enemy_for / exploration（随机点揭成战斗、搜索遭遇现造）", "use": "只读：临时遭遇按 as_type 视图 + 当前探索度复演，不造、不写"},
	{"at": "save / load", "use": "Mod297Run.save / restore（开关）"},
]


static func save(cfg: Mod297Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod297Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod297Config.from({})
	return Mod297Config.from(m["cfg"])
