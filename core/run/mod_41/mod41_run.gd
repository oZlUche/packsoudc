## MOD-41：存档 = mod41（开关、已开战的回执）。旧档没有 mod41 = 全开、无开战。
class_name Mod41Run
extends RefCounted

const KEY := "mod41"

const HOST_POINTS := [
	{"at": "the fight start (snapshot of the switch)", "use": "Mod41Fight.fight(cfg, rec, q)"},
	{"at": "save / load", "use": "Mod41Run.save / restore"},
]


static func save(cfg: Mod41Config, rec: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "fights": (rec.get("fights", {}) as Dictionary).duplicate(true)}}


## [配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [Mod41Config.from({}), Mod41Fight.fresh_rec()]
	var m: Dictionary = _ints(raw)
	var cfg := Mod41Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod41Config.from({})
	return [cfg, {"fights": m.get("fights", {}) if m.get("fights") is Dictionary else {}}]


static func round_trip(cfg: Mod41Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(cfg, rec)))
	return restore(back as Dictionary)


static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), roundf(float(v))):
		return int(roundf(float(v)))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	if v is Array:
		var arr: Array = []
		for x in v:
			arr.append(_ints(x))
		return arr
	return v
