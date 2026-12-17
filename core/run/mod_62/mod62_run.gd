## MOD-62：存档 = MOD-54 原存档（Mod54Run：账本原文、升级、各场闪避状态）+ 各场识破快照 + 本卡配置。读回不重开、不补记。
class_name Mod62Run
extends RefCounted

const KEY := "mod62"

const HOST_POINTS := [
	{"at": "the pack upgrade (offer / pick / skip)", "use": "Mod62See.offer / pick / skip"},
	{"at": "the pack preview", "use": "Mod62See.look(state, cfg, insight)"},
	{"at": "the fight start", "use": "Mod62See.start(state, cfg, id, o) (no see in o)"},
	{"at": "each fight event", "use": "Mod62See.send(state, id, ev)"},
	{"at": "save / load", "use": "Mod62Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod62Config) -> Dictionary:
	return {"s54": Mod54Run.save(st["s54"], cfg.c54), KEY: {"v": int(st["v"]), "snaps": var_to_str(st["snaps"]), "cfg": cfg.to_dict()}}


## [状态, 配置]；旧档没有 mod62 = 键按默认、没有快照
static func restore(d: Dictionary) -> Array:
	var back54: Array = Mod54Run.restore(d.get("s54", {}) if d.get("s54") is Dictionary else {})
	var m: Variant = d.get(KEY)
	if not m is Dictionary:
		return [{"v": Mod62See.V, "s54": back54[0], "snaps": {}}, Mod62Config.from({})]
	var md: Dictionary = m
	var cfg := Mod62Config.from_dict(Mod54Run._ints(md["cfg"])) if md.get("cfg") is Dictionary else Mod62Config.from({})
	var snaps: Variant = str_to_var(String(md.get("snaps", "{}")))
	return [{"v": int(md.get("v", Mod62See.V)), "s54": back54[0], "snaps": snaps if snaps is Dictionary else {}}, cfg]


static func round_trip(st: Dictionary, cfg: Mod62Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
