## MOD-20：演练与开关快照一起存读，以及交一线的接线点。演练记录仍归原演练（to_dict / restore）；本层只多存 "mod20" 一键。
## 旧档没有快照 = 原版（全开），source 记 missing，不补写。
class_name Mod20Run
extends RefCounted

const KEY := "mod20"

const HOST_POINTS := [
	{"at": "practice map: move preview and step (look / step_to, s1 / s2 / auto asks)", "use": "Mod20Move.look / step_to(p, id, cfg, opts)"},
	{"at": "03S1 / 03S2 ask keys", "use": "Mod20Move.asks(p, id, cfg)"},
	{"at": "opening shield line on the map (03P1)", "use": "Mod20Guard.shield(p, cfg)"},
	{"at": "a fight's start (plan_of) and the fight (play)", "use": "Mod20Guard.lock(carried, held, cfg, picks, cap) / Mod20Guard.play(scene, cfg, tune)"},
	{"at": "practice save / restore", "use": "Mod20Run.save(p, cfg) / Mod20Run.restore(d)"},
]


static func save(p: P07BrutusLoadPractice, cfg: Mod20Config) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = cfg.to_dict()
	return d


## [practice, config]
static func restore(d: Dictionary) -> Array:
	var p := P07BrutusLoadPractice.restore(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod20Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod20Config.from_dict(raw)
	else:
		cfg = Mod20Config.from({})
		for key in Mod20Keys.ORDER:
			cfg.sources[key] = "missing"
	return [p, cfg]
