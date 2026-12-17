## MOD-65：存档 = mod65（开关、已结束的回执、未打完的一场）。旧档没有 mod65 = 全开、无开战。
class_name Mod65Run
extends RefCounted

const KEY := "mod65"

const HOST_POINTS := [
	{"at": "the fight start: freeze held 01P1 / see copies / insight from the pack, snapshot the switches",
		"use": "Mod65Fight.open(cfg, rec, q)"},
	{"at": "each fight event in order (own hit, foe blow, other loss)", "use": "Mod65Fight.next(rec, fight)"},
	{"at": "the fight end", "use": "Mod65Fight.finish(rec, fight)"},
	{"at": "save / load (also mid-fight)", "use": "Mod65Run.save / restore"},
]


static func save(cfg: Mod65Config, rec: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "fights": (rec.get("fights", {}) as Dictionary).duplicate(true),
		"open": (rec.get("open", {}) as Dictionary).duplicate(true)}}


## [配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [Mod65Config.from({}), Mod65Fight.fresh_rec()]
	var m: Dictionary = _ints(raw)
	var cfg := Mod65Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod65Config.from({})
	return [cfg, {"fights": m.get("fights", {}) if m.get("fights") is Dictionary else {},
		"open": m.get("open", {}) if m.get("open") is Dictionary else {}}]


static func round_trip(cfg: Mod65Config, rec: Dictionary) -> Array:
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
