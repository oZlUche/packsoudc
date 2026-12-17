## MOD-43：存档 = 原预查演练（唯一一份装备状态）+ mod43（存档号、下一场次、四键原始配置、已锁定的开战）。
## 旧档没有 mod43 = 四键默认、无开战。
class_name Mod43Run
extends RefCounted

const KEY := "mod43"
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const HOST_POINTS := [
	{"at": "the equipment page", "use": "Mod43Desk.look(state, cfg)"},
	{"at": "precheck / appraisal / put on / take off", "use": "Mod43Desk.intent + Mod43Desk.submit"},
	{"at": "the fight start (locks per trip and scene)", "use": "Mod43Desk.fight(state, cfg, scene)"},
	{"at": "save / load", "use": "Mod43Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod43Config) -> Dictionary:
	return {"practice": (st["p"] as P07AppraiserCheckPractice).to_dict(), KEY: {"save": String(st["save"]), "scene": int(st["scene"]),
		"cfg": cfg.to_dict(), "fights": (st["rec"]["fights"] as Dictionary).duplicate(true)}}


## [状态, 配置]
static func restore(d: Dictionary, save_id: String = "") -> Array:
	var p := P07AppraiserCheckPractice.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [{"save": save_id, "p": p, "rec": Mod40Gear.fresh_rec(), "scene": 1}, Mod43Config.from({})]
	var m: Dictionary = R.ints(raw)
	var cfg := Mod43Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod43Config.from({})
	var fights: Dictionary = m.get("fights", {}) if m.get("fights") is Dictionary else {}
	return [{"save": String(m.get("save", save_id)), "p": p, "rec": {"fights": fights}, "scene": int(m.get("scene", 1))}, cfg]


static func round_trip(st: Dictionary, cfg: Mod43Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
