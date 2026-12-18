## MOD-252 宿主接点。只存开关（"mod252" = {cfg}）；明细只在这一下内存里，不进存档。轴本身每场新建（战斗结束清空）。
class_name Mod252Run
extends RefCounted

const KEY := "mod252"

const HOST_POINTS := [
	{"at": "core/battle/effects/shift_axis.gd apply / room / shift", "use": "接线时由出手处（含 ReactionResolver 的反应效果）调 Mod252Axis.run(rc, eff, cfg) 代替直接 apply（关时等于原 apply）"},
	{"at": "core/battle/combatant_runtime.gd axis_stacks / axis_system / axis_carried / axis_total / item_stat", "use": "只读：三层与属性终值"},
	{"at": "save / load", "use": "Mod252Run.save / restore（开关）"},
]


static func save(cfg: Mod252Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod252Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod252Config.from({})
	return Mod252Config.from(m["cfg"])
