## MOD-450 宿主接点。只存开关（"mod450" = {cfg}）；逐包现算，不进存档；只读，不改宿主。
class_name Mod450Run
extends RefCounted

const KEY := "mod450"

const HOST_POINTS := [
	{"at": "core/battle/effects/low_hp_empower.gd apply", "use": "按施加者当时生命与上限判门槛，改正在结算的包"},
	{"at": "core/battle/triggers/on_before_damage.gd（DEALT）", "use": "本方施加的受伤前规则"},
	{"at": "core/battle/damage/damage_resolver.gd resolve", "use": "原量、百分比合计与实扣"},
	{"at": "core/battle/resource_pool.gd change / set_max", "use": "生命与上限的变动"},
	{"at": "save / load", "use": "Mod450Run.save / restore（开关）"},
]


static func save(cfg: Mod450Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod450Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod450Config.from({})
	return Mod450Config.from(m["cfg"])
