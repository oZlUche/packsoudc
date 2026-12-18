## MOD-54：存档 = 账本原文（P07ActionLedger.to_text）+ MOD-31 记录 + 各场闪避状态与回执（Godot 文本）+ 原始配置。
## 读回不重开、不补记攻击。旧档没有 mod54 = 键按默认。
class_name Mod54Run
extends RefCounted

const KEY := "mod54"

const HOST_POINTS := [
	{"at": "a normal upgrade offer / pick / skip", "use": "Mod54Growth.offer / pick / skip"},
	{"at": "the fight start (copies read here, 0 included)", "use": "Mod54Growth.start(state, cfg, id, opts)"},
	{"at": "each fight event", "use": "Mod54Growth.send(state, id, event)"},
	{"at": "a dev switch change mid-fight", "use": "Mod54Growth.retune(state, id, cfg)"},
	{"at": "save / load", "use": "Mod54Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod54Config) -> Dictionary:
	var L: Variant = Mod54Keys.get_script_at(Mod54Keys.LEDGER)
	return {"v": int(s["v"]), "save": String(s["save"]), "trip": String(s["trip"]),
		"ledger": String(L.to_text(s["ledger"])) if L != null and not (s["ledger"] as Dictionary).is_empty() else "",
		"rec31": var_to_str(s["rec31"]), "fights": var_to_str(s["fights"]), KEY: cfg.to_dict()}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod54Config.from_dict(_ints(raw) as Dictionary) if raw is Dictionary else Mod54Config.from({})
	var L: Variant = Mod54Keys.get_script_at(Mod54Keys.LEDGER)
	var text := String(d.get("ledger", ""))
	var s := {"v": int(d.get("v", Mod54Growth.V)), "save": String(d.get("save", "")), "trip": String(d.get("trip", "")),
		"ledger": L.from_text(text) if L != null and text != "" else {}, "rec31": str_to_var(String(d.get("rec31", "{}"))),
		"fights": str_to_var(String(d.get("fights", "{}")))}
	return [s, cfg]


static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_ints(x))
		return a
	return v


static func round_trip(s: Dictionary, cfg: Mod54Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
