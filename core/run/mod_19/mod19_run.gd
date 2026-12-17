## MOD-19：演练与开关快照一起存读，以及交一线的接线点。演练记录仍归原演练（to_dict / restore）；本层只多存 "mod19" 一键。
## 旧档没有快照 = 原版（全开），source 记 missing，不补写。
class_name Mod19Run
extends RefCounted

const KEY := "mod19"

const HOST_POINTS := [
	{"at": "practice window steps (look / step_to / walk_to / walk_on)", "use": "Mod19Return.look / step_to / walk_to / walk_on(p, ..., cfg)"},
	{"at": "07S4 pocket key, 07S2 again / pass keys", "use": "Mod19Return.arm_pocket / again / pass_again"},
	{"at": "encounter over", "use": "Mod19Return.end_encounter(p, cfg)"},
	{"at": "batch choice keys (keep / swap / split)", "use": "Mod19Return.keep_batch / swap_batch / split_item"},
	{"at": "bag weight line (07P3), opening shield line and fight (07P4)", "use": "Mod19Carry.move_weight / cuts / shield(p, cfg)"},
	{"at": "pick up / put down on the ground", "use": "Mod19Carry.pick / put (no switch: original uid)"},
	{"at": "practice save / restore", "use": "Mod19Run.save(p, cfg) / Mod19Run.restore(d)"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = cfg.to_dict()
	return d


## [practice, config]
static func restore(d: Dictionary) -> Array:
	var p := P07ScavengerReturnPractice.restore(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod19Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod19Config.from_dict(raw)
	else:
		cfg = Mod19Config.from({})
		for key in Mod19Keys.ORDER:
			cfg.sources[key] = "missing"
	return [p, cfg]
