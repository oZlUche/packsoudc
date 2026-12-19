## MOD-456 宿主接点。只存开关（"mod456" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod456Run
extends RefCounted

const KEY := "mod456"

const HOST_POINTS := [
	{"at": "core/battle/combatant_runtime.gd from_spec / _register", "use": "每件每条规则登记一个实例：侧别、来源 UID、次序键"},
	{"at": "core/battle/rule_runtime.gd state", "use": "冷却就绪时刻、已用次数记在实例上，不记在共用定义上"},
	{"at": "core/battle/cadences/cooldown_cadence.gd next_time / commit", "use": "按件属性的冷却起算"},
	{"at": "core/battle/costs/uses_cost.gd、resource_cost.gd", "use": "限次与耐力，付不起记跳过"},
	{"at": "save / load", "use": "Mod456Run.save / restore（开关）"},
]


static func save(cfg: Mod456Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod456Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod456Config.from({})
	return Mod456Config.from(m["cfg"])
