## MOD-238 宿主接点。只存开关（"mod238" = {cfg}）；明细不存，每次从原结算现取。
class_name Mod238Run
extends RefCounted

const KEY := "mod238"

const HOST_POINTS := [
	{"at": "core/battle/effects/apply_status.gd give（before_status 之前 / 之后）", "use": "只读：Mod238Marks.observe(ctx, victim, def, n, 原 give) 前后拍印、取实际 N 与扣层"},
	{"at": "core/battle/reactions/reaction_resolver.gd strongest_other / find / _consume", "use": "只读：Mod238Marks.predict 按原判据列平局依据与逐个扣层"},
	{"at": "战后回放（BattleContext.log）", "use": "Mod238Marks.from_log(ctx, side)"},
	{"at": "save / load", "use": "Mod238Run.save / restore（开关）"},
]


static func save(cfg: Mod238Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod238Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod238Config.from({})
	return Mod238Config.from(m["cfg"])
