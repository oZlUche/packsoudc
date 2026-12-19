## MOD-49：存档 = 一场（背包、持牌、锁定快照、一份闪避状态，按 Godot 文本存，格子坐标与整数原样回来）+ 原始开关表。
## 读回不重算已锁的一场。
class_name Mod49Run
extends RefCounted

const KEY := "mod49"

const HOST_POINTS := [
	{"at": "the pre-fight page: opening dodge numbers and the plain / feint choice", "use": "Mod49Fight.start_of / options / choose / ticket(st, cfg)"},
	{"at": "the fight confirm", "use": "Mod49Fight.fix(st, cfg, ticket)"},
	{"at": "each foe action in the fight", "use": "Mod49Fight.send(st, event)"},
	{"at": "save / load", "use": "Mod49Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod49Config) -> Dictionary:
	return {"st": var_to_str(st), KEY: cfg.to_dict()}


## [一场, 配置]
static func restore(d: Dictionary) -> Array:
	var back: Variant = str_to_var(String(d.get("st", ""))) if d.get("st") is String else null
	var st: Dictionary = back if back is Dictionary else {}
	var raw: Variant = d.get(KEY)
	var cfg := Mod49Config.from_dict(raw) if raw is Dictionary else Mod49Config.from({})
	return [st, cfg]


static func round_trip(st: Dictionary, cfg: Mod49Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
