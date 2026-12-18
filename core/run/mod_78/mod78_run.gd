## MOD-78：演练、开关与卸货绑定一起存读。演练记录仍归原演练（to_dict / restore）；本层只多存 "mod78" 一键。
## 旧档没有快照 = 原版（开），source 记 missing；没有绑定证据 = 没选（不按同名货自动补绑）。
class_name Mod78Run
extends RefCounted

const KEY := "mod78"

const HOST_POINTS := [
	{"at": "pre-fight bag pick of the good to unload (03S4)", "use": "Mod78Unload.choose(p, cfg, st, key) / clear(st)"},
	{"at": "a fight's start (plan_of, locked per fight)", "use": "Mod78Unload.start(p, cfg, st, opts) / check(p, cfg, st)"},
	{"at": "the fight", "use": "Mod78Unload.fight(p, cfg, st, scene, opts)"},
	{"at": "practice save / restore", "use": "Mod78Run.save(p, cfg, st) / Mod78Run.restore(d)"},
	{"file": "core/run/faith/p07_brutus_load_fight.gd", "use": "plan_of / play stay the original"},
]


static func save(p: P07BrutusLoadPractice, cfg: Mod78Config, st: Dictionary) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = {"config": cfg.to_dict(), "bind": (st.get("bind", {}) as Dictionary).duplicate(true)}
	return d


## [practice, config, state]
static func restore(d: Dictionary) -> Array:
	var p := P07BrutusLoadPractice.restore(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod78Config
	var st := Mod78Unload.new_state()
	if raw is Dictionary and (raw as Dictionary).get("config") is Dictionary:
		cfg = Mod78Config.from_dict((raw as Dictionary)["config"])
		var b: Variant = (raw as Dictionary).get("bind", {})
		if b is Dictionary:
			st["bind"] = (b as Dictionary).duplicate(true)
	else:
		cfg = Mod78Config.from({})
		for key in Mod78Keys.ORDER:
			cfg.sources[key] = "missing"
	return [p, cfg, st]
