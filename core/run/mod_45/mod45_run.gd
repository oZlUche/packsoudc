## MOD-45：存档 = 原演练 + mod45（两边开关、确认号与没记下的留籽）。旧档没有 mod45 = 全开、无确认。
class_name Mod45Run
extends RefCounted

const KEY := "mod45"
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")

const HOST_POINTS := [
	{"at": "practice search / buy / go / soil / graft / end_chapter (core/run/faith/p07_gardener_seed_practice.gd)", "use": "Mod21Garden.<same name>(p, cfg.c21, ...)"},
	{"at": "the crop list handed to the pot: source, chapter, uid, pouch reason, used", "use": "Mod45Meal.rows / row(p, cfg, uid)"},
	{"at": "the soup choice before a fight (preview)", "use": "Mod45Meal.look(p, cfg, a, b)"},
	{"at": "the fight confirm (with or without a soup)", "use": "Mod45Meal.fight(p, cfg, rec, {soup, row, id, look})"},
	{"at": "eating raw", "use": "Mod45Meal.eat(p, cfg, rec, uid)"},
	{"at": "save / load", "use": "Mod45Run.save / restore"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod45Config, rec: Dictionary) -> Dictionary:
	return {"practice": p.to_dict(), KEY: {"cfg": cfg.to_dict(), "confirms": (rec.get("confirms", {}) as Dictionary).duplicate(true),
		"dropped": (rec.get("dropped", []) as Array).duplicate(true)}}


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var p := P.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [p, Mod45Config.from({}), Mod45Meal.fresh_rec()]
	var m: Dictionary = P.ints(raw)
	var cfg := Mod45Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod45Config.from({})
	return [p, cfg, {"confirms": m.get("confirms", {}) if m.get("confirms") is Dictionary else {},
		"dropped": m.get("dropped", []) if m.get("dropped") is Array else []}]


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod45Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
