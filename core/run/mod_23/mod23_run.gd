## MOD-23：开关快照随演练窗口状态一起存读，以及交一线的接线点。原演练不写存档（窗口状态只在打开时留着，
## [method P07MarcusFormationPractice.state_text]）；本层只多存 "mod23" 一键。旧状态没有快照 = 原版（全开），source 记 missing。
class_name Mod23Run
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")

const KEY := "mod23"

const HOST_POINTS := [
	{"at": "a fight's start: the opening snapshot (core/run/faith/p07_marcus_formation_practice.gd play)", "use": "Mod23Fight.lock(cfg) once, then Mod23Fight.play(scene, fight, tune, snap)"},
	{"at": "plan preview before a fight (plan_of)", "use": "Mod23Fight.plan(scene, fight, tune, snap)"},
	{"at": "card rows: enabled / reason per id", "use": "Mod23Config.allowed(held, key)"},
	{"at": "practice window state text", "use": "Mod23Run.save(state, cfg) / Mod23Run.restore(text)"},
]


## 窗口状态 + 开关快照，存成文本
static func save(st: Dictionary, cfg: Mod23Config) -> String:
	var d: Dictionary = JSON.parse_string(P.state_text(st))
	d[KEY] = cfg.to_dict()
	return JSON.stringify(d, "", true)


## [state, config]
static func restore(text: String) -> Array:
	var parsed: Variant = JSON.parse_string(text)
	var d: Dictionary = parsed if parsed is Dictionary else {}
	var st := P.state_from(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod23Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod23Config.from_dict(raw)
	else:
		cfg = Mod23Config.from({})
		for key in Mod23Keys.ORDER:
			cfg.sources[key] = "missing"
	return [st, cfg]
