## MOD-61：存档 = MOD-56 状态（内含唯一的共享账本）+ 已结战果 + 配置。读回把 JSON 整数还原。
class_name Mod61Run
extends RefCounted

const KEY := "mod61"

const HOST_POINTS := [
	{"at": "the pack upgrade (offer / pick)", "use": "Mod61Battle.offer / pick"},
	{"at": "the action page (preview)", "use": "Mod61Battle.look(state, cfg, act, q)"},
	{"at": "the action confirm (ambush / fight)", "use": "Mod61Battle.go(state, cfg, it, req, q, write_ok)"},
	{"at": "the fight end (back to the pack)", "use": "Mod61Battle.end(state, req, won)"},
	{"at": "save / load", "use": "Mod61Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod56Config) -> Dictionary:
	return {KEY: st.duplicate(true), "cfg": cfg.to_dict()}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var st: Dictionary = Mod41Run._ints(d.get(KEY, {})) if d.get(KEY) is Dictionary else {}
	var c: Variant = d.get("cfg")
	return [st, Mod56Config.from_dict(Mod41Run._ints(c)) if c is Dictionary else Mod56Config.from({})]


static func round_trip(st: Dictionary, cfg: Mod56Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
