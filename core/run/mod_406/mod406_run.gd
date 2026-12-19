## MOD-406 宿主接点。只存开关（"mod406" = {cfg}）；重建现算，不进存档；不改成长进账。
class_name Mod406Run
extends RefCounted

const KEY := "mod406"

const HOST_POINTS := [
	{"at": "core/run/run_state.gd battle_summary / _wire_faith_power（battle_finished → node_type）", "use": "原入口照调；Mod406Deeds 从同一份战斗记录独立重建出手种类与战斗类型"},
	{"at": "core/run/faith/deeds/distinct_items_fired_deed.gd gain", "use": "原入口照调，对照独立得分"},
	{"at": "core/run/faith/deeds/battle_deed.gd gain", "use": "原入口照调，对照独立得分"},
	{"at": "core/battle/battle_sim.gd run / core/battle/battle_compiler.gd compile_board", "use": "只读：真实战斗样本"},
	{"at": "save / load", "use": "Mod406Run.save / restore（开关）"},
]


static func save(cfg: Mod406Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod406Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod406Config.from({})
	return Mod406Config.from(m["cfg"])
