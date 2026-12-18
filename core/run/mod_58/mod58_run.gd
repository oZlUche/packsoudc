## MOD-58：存档 = MOD-54 存档（账本、MOD-31 记录、各场闪避状态与回执）+ 本层方案、行、战斗锁、原始配置。
## 读回不重开、不补记、不回满必闪。旧档没有 mod58 = 键按默认。
class_name Mod58Run
extends RefCounted

const KEY := "mod58"

const HOST_POINTS := [
	{"at": "the pack upgrade offer / pick / skip", "use": "Mod58Fight.offer / pick / skip"},
	{"at": "the pack plan choice before a fight", "use": "Mod58Fight.options / ticket(state, cfg, feint_held, choice)"},
	{"at": "the fight start (one dodge state)", "use": "Mod58Fight.begin(state, cfg, id, ticket, feint_held, base)"},
	{"at": "each fight event", "use": "Mod58Fight.send(state, id, event)"},
	{"at": "back in the pack after the fight", "use": "Mod58Fight.end(state, id)"},
	{"at": "save / load", "use": "Mod58Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod58Config) -> Dictionary:
	return {"v": int(s["v"]), "s54": Mod54Run.save(s["s54"], cfg.c54), "plans": var_to_str(s["plans"]), "rows": var_to_str(s["rows"]),
		"battle": String(s["battle"]), KEY: cfg.to_dict()}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod58Config.from_dict(Mod54Run._ints(raw) as Dictionary) if raw is Dictionary else Mod58Config.from({})
	var b54: Array = Mod54Run.restore(d.get("s54", {}) as Dictionary)
	return [{"v": int(d.get("v", Mod58Fight.V)), "s54": b54[0], "plans": str_to_var(String(d.get("plans", "{}"))),
		"rows": str_to_var(String(d.get("rows", "{}"))), "battle": String(d.get("battle", ""))}, cfg]


static func round_trip(s: Dictionary, cfg: Mod58Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
