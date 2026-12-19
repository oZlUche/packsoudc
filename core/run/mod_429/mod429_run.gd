## MOD-429 宿主接点。只存开关（"mod429" = {cfg}）；逐项现核，不进存档；覆盖样例只在临时目录与内存里做，用后恢复原表。
class_name Mod429Run
extends RefCounted

const KEY := "mod429"

const HOST_POINTS := [
	{"at": "core/battle/damage/damage_types.gd get_def / has / family_of / name_of / describe / nature / ids", "use": "原入口照调；Mod429Catalog 逐 ID 列查表结果"},
	{"at": "core/battle/damage/damage_types.gd load_dir / register / reset_to_builtins", "use": "原入口照调（临时目录样例）；前后存取原表快照并恢复"},
	{"at": "core/battle/damage/damage_packet.gd def", "use": "原入口照调：伤害包每次按类型名现查"},
	{"at": "save / load", "use": "Mod429Run.save / restore（开关）"},
]


static func save(cfg: Mod429Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod429Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod429Config.from({})
	return Mod429Config.from(m["cfg"])
