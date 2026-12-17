## MOD-24：演练与开关快照一起存读，以及交一线的接线点。演练记录仍归原演练（to_dict / restore）；本层只多存 "mod24" 一键。
## 旧档没有快照 = 原版（全开），source 记 missing，不补写。
class_name Mod24Run
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")

const KEY := "mod24"

const HOST_POINTS := [
	{"at": "star skill button and target lighting (skill_why / rows)", "use": "Mod24Star.skill_why(p, cfg)"},
	{"at": "target preview and confirm (two / far / avoid asks)", "use": "Mod24Star.preview / confirm(p, cfg, id, opts)"},
	{"at": "a waiting result (choose / adopt / keep)", "use": "Mod24Star.choose / adopt / keep(p, cfg)"},
	{"at": "a map step and arrival (markers, fights' shield and bonus, exp)", "use": "Mod24Star.step_to(p, cfg, id) / Mod24Star.reads(p, cfg)"},
	{"at": "chapter change", "use": "Mod24Star.next_chapter(p, cfg)"},
	{"at": "practice save / restore", "use": "Mod24Run.save(p, cfg) / Mod24Run.restore(d)"},
]


static func save(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = cfg.to_dict()
	return d


## [practice, config]
static func restore(d: Dictionary) -> Array:
	var p := P.restore(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod24Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod24Config.from_dict(raw)
	else:
		cfg = Mod24Config.from({})
		for key in Mod24Keys.ORDER:
			cfg.sources[key] = "missing"
	return [p, cfg]


## 存成文本再读回：[practice, config]
static func round_trip(p: P07StarRerollPractice, cfg: Mod24Config) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg)))
	return restore(parsed if parsed is Dictionary else {})
