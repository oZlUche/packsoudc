## MOD-57：存档 = MOD-50 存档（账本、池、回执、背包）+ 本层回执与原始配置。读回不重掷、不重扣。旧档没有 mod57 = 键按默认。
class_name Mod57Run
extends RefCounted

const KEY := "mod57"

const HOST_POINTS := [
	{"at": "the action page (rows, the steal row's chance and cost from the real quote)", "use": "Mod57Menu.view(state, cfg, encounter)"},
	{"at": "a row's plan shown to the player", "use": "Mod57Menu.look(state, cfg, act, req, encounter)"},
	{"at": "the confirm (one roll, one charge)", "use": "Mod57Menu.go(state, cfg, plan, req, encounter, write_ok)"},
	{"at": "the pick and the tidy after a paid hand", "use": "Mod57Menu.pick / tidied"},
	{"at": "no action page (practice only)", "use": "Mod57Menu.practice(state, cfg)"},
	{"at": "save / load", "use": "Mod57Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod57Config) -> Dictionary:
	return {"v": int(s["v"]), "s50": Mod50Run.save(s["s50"], cfg.c50), "rec": var_to_str(s["rec"]), KEY: cfg.to_dict()}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod57Config.from_dict(P07TrialCasework._nums(raw) as Dictionary) if raw is Dictionary else Mod57Config.from({})
	var b50: Array = Mod50Run.restore(d.get("s50", {}) as Dictionary)
	return [{"v": int(d.get("v", Mod57Menu.V)), "s50": b50[0], "rec": str_to_var(String(d.get("rec", "{}")))}, cfg]


static func round_trip(s: Dictionary, cfg: Mod57Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
