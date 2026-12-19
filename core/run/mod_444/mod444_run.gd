## MOD-444 宿主接点。只存开关（"mod444" = {cfg}）；逐包现算，不进存档；只读，不改宿主。
class_name Mod444Run
extends RefCounted

const KEY := "mod444"

const HOST_POINTS := [
	{"at": "core/battle/effects/deal_damage.gd deal / hp_part", "use": "原效果照跑：基础值、比例取值对象与取值时点"},
	{"at": "core/battle/combat_effect.gd resolve_targets", "use": "受击次序 SELF / OPPONENT / BOTH（主人在前）"},
	{"at": "core/battle/damage/damage_resolver.gd _trace（raw_in / hp_before / hp_after）", "use": "逐包读进管线的原量与受击前后生命"},
	{"at": "core/battle/battle_sim.gd run_context", "use": "固定种子多包实战"},
	{"at": "save / load", "use": "Mod444Run.save / restore（开关）"},
]


static func save(cfg: Mod444Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod444Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod444Config.from({})
	return Mod444Config.from(m["cfg"])
