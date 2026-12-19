## MOD-445 宿主接点。只存开关（"mod445" = {cfg}）；逐件现算，不进存档；只读，不改宿主。
class_name Mod445Run
extends RefCounted

const KEY := "mod445"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd bag_fx_of", "use": "整件所在且对口的包；跨包、不对口、无包 = 无"},
	{"at": "core/battle/compiler.gd _apply_bag_effects / _scale_resource_base", "use": "资源基础值（max_* / regen_* 正值）按倍率取整"},
	{"at": "core/battle/compiler.gd amount_scaled_rules", "use": "规则固定获得量（正数、不读属性）按倍率取整，改副本"},
	{"at": "core/battle/compiler.gd extra_uses_rules", "use": "每场限次 UsesCost 加次数，改副本"},
	{"at": "core/battle/battle_sim.gd run_context", "use": "实战生效次数与每次回复量"},
	{"at": "save / load", "use": "Mod445Run.save / restore（开关）"},
]


static func save(cfg: Mod445Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod445Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod445Config.from({})
	return Mod445Config.from(m["cfg"])
