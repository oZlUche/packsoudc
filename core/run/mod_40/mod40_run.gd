## MOD-40：存档 = 原预查演练 + mod40（开关、已锁定的开战）。旧档没有 mod40 = 全开、无开战。
class_name Mod40Run
extends RefCounted

const KEY := "mod40"
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const HOST_POINTS := [
	{"at": "the equipment page (rows, shield, damage)", "use": "Mod40Gear.look(state, cfg)"},
	{"at": "putting on / taking off", "use": "Mod40Gear.wear(state, cfg, uid, on, seen)"},
	{"at": "the fight start (locks)", "use": "Mod40Gear.fight(state, cfg, rec, id, row)"},
	{"at": "save / load", "use": "Mod40Run.save / restore"},
]


static func save(p: P07AppraiserCheckPractice, cfg: Mod40Config, rec: Dictionary) -> Dictionary:
	return {"practice": p.to_dict(), KEY: {"cfg": cfg.to_dict(), "fights": (rec.get("fights", {}) as Dictionary).duplicate(true)}}


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var p := P07AppraiserCheckPractice.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [p, Mod40Config.from({}), Mod40Gear.fresh_rec()]
	var m: Dictionary = R.ints(raw)
	var cfg := Mod40Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod40Config.from({})
	return [p, cfg, {"fights": m.get("fights", {}) if m.get("fights") is Dictionary else {}}]


static func round_trip(p: P07AppraiserCheckPractice, cfg: Mod40Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
