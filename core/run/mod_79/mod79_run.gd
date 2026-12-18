## MOD-79 存读：原演练 to_dict 外只多一键 "mod79" {cfg, done（已答的章末请求）}。旧档没有 mod79 = 开、无已答。
class_name Mod79Run
extends RefCounted

const KEY := "mod79"
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")

const HOST_POINTS := [
	{"at": "chapter-end preview (carry a crop or not)", "use": "Mod79Carry.look(state, cfg, uid)"},
	{"at": "chapter-end confirm", "use": "Mod79Carry.end(state, cfg, rec, {req, stamp, uid})"},
	{"at": "the carried crop's line in the next chapter", "use": "Mod79Carry.carried(state)"},
	{"at": "save / load", "use": "Mod79Run.save / restore"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod79Config, rec: Dictionary) -> Dictionary:
	return {"practice": p.to_dict(), KEY: {"cfg": cfg.to_dict(), "done": (rec.get("done", {}) as Dictionary).duplicate(true)}}


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var p := P.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [p, Mod79Config.from({}), Mod79Carry.fresh_rec()]
	var m: Dictionary = P.ints(raw)
	var cfg := Mod79Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod79Config.from({})
	return [p, cfg, {"done": m.get("done", {}) if m.get("done") is Dictionary else {}}]


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod79Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
