## MOD-243 宿主接点。只存开关（"mod243" = {cfg}）；明细只在这一下内存里，不进存档。
class_name Mod243Run
extends RefCounted

const KEY := "mod243"

const HOST_POINTS := [
	{"at": "core/battle/effects/convert_status.gd apply", "use": "接线时由出手处调 Mod243Convert.run(rc, eff, cfg) 代替直接 apply（关时等于原 apply）"},
	{"at": "core/battle/effects/remove_status.gd take / apply_status.gd give", "use": "只读：从这一下发出的 status_unstacked(reason converted) / status_stacked / status_applied 取实际"},
	{"at": "core/battle/combatant_runtime.gd guard_buff / BuffInstance.removable", "use": "只读：保底层数与可移除层数"},
	{"at": "save / load", "use": "Mod243Run.save / restore（开关）"},
]


static func save(cfg: Mod243Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod243Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod243Config.from({})
	return Mod243Config.from(m["cfg"])
