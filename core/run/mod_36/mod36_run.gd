## MOD-36：存档 = 原演练 + mod36（开关、确认号与没记下的留籽）。旧档没有 mod36 = 全开、无确认。
class_name Mod36Run
extends RefCounted

const KEY := "mod36"
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")

const HOST_POINTS := [
	{"at": "the soup choice before a fight (preview)", "use": "Mod36Soup.look(state, cfg, a, b)"},
	{"at": "the fight confirm (with or without a soup)", "use": "Mod36Soup.fight(state, cfg, rec, {soup, row, id, look})"},
	{"at": "eating raw", "use": "Mod36Soup.eat(state, cfg, rec, uid)"},
	{"at": "save / load", "use": "Mod36Run.save / restore"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod36Config, rec: Dictionary) -> Dictionary:
	return {"practice": p.to_dict(), KEY: {"cfg": cfg.to_dict(), "confirms": (rec.get("confirms", {}) as Dictionary).duplicate(true),
		"dropped": (rec.get("dropped", []) as Array).duplicate(true)}}


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var p := P.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [p, Mod36Config.from({}), Mod36Soup.fresh_rec()]
	var m: Dictionary = P.ints(raw)
	var cfg := Mod36Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod36Config.from({})
	return [p, cfg, {"confirms": m.get("confirms", {}) if m.get("confirms") is Dictionary else {},
		"dropped": m.get("dropped", []) if m.get("dropped") is Array else []}]


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod36Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
