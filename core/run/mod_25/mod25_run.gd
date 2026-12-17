## MOD-25：按敌分开的侦察记录与开关快照一起存读，以及交一线的接线点。记录仍归原规则（一敌一份）；本层只多存 "mod25" 一键。
## 旧档没有快照 = 原版（全开），source 记 missing。JSON 读回的整数还原成整数。
class_name Mod25Run
extends RefCounted

const KEY := "mod25"

const HOST_POINTS := [
	{"at": "a map step toward a marked foe (walk)", "use": "Mod25Scout.walk(state, to, cfg)"},
	{"at": "probe choice beside the foe (1 / 2 / 3, cancel = no submit)", "use": "Mod25Scout.probe_why / probe(state, n, cfg)"},
	{"at": "a fight's start: raid share and first strikes", "use": "Mod25Scout.lock(state, cfg, rush_held) once, then Mod25Scout.opening(snap, foe_hp, foe0, me0)"},
	{"at": "save / load of the per-foe records", "use": "Mod25Run.save(records, cfg) / Mod25Run.restore(d)"},
]


## [param records] {敌: 侦察记录}
static func save(records: Dictionary, cfg: Mod25Config) -> Dictionary:
	return {"v": 1, "records": records.duplicate(true), KEY: cfg.to_dict()}


## [records, config]
static func restore(d: Dictionary) -> Array:
	var recs: Dictionary = _ints(d.get("records", {})) if d.get("records") is Dictionary else {}
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod25Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod25Config.from_dict(raw)
	else:
		cfg = Mod25Config.from({})
		for key in Mod25Keys.ORDER:
			cfg.sources[key] = "missing"
	return [recs, cfg]


static func round_trip(records: Dictionary, cfg: Mod25Config) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(records, cfg)))
	return restore(parsed if parsed is Dictionary else {})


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
