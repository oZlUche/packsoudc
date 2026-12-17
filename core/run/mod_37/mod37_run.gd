## MOD-37：存档 = 原求饶账状态（钱包副本、余次、成交、版本）+ mod37 开关。旧档没有 mod37 = 全开。
class_name Mod37Run
extends RefCounted

const KEY := "mod37"

const HOST_POINTS := [
	{"at": "the ransom tray (preview)", "use": "Mod37Tray.look(state, cfg, q)"},
	{"at": "the ransom confirm", "use": "Mod37Tray.deal(state, cfg, q, quote)"},
	{"at": "the receipt", "use": "Mod37Tray.receipt(before, out, q, bag)"},
	{"at": "save / load", "use": "Mod37Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod37Config) -> Dictionary:
	return {"ransom": s.duplicate(true), KEY: {"cfg": cfg.to_dict()}}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var s: Dictionary = _ints(d.get("ransom", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary or not (raw as Dictionary).get("cfg") is Dictionary:
		return [s, Mod37Config.from({})]
	return [s, Mod37Config.from_dict(_ints((raw as Dictionary)["cfg"]))]


static func round_trip(s: Dictionary, cfg: Mod37Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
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
