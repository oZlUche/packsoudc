## MOD-42：存档 = MOD-39 的存档形状（原池走 L2-15 文字形式）+ 本层三键原始配置。旧档没有 mod42 = 三键按默认。
class_name Mod42Run
extends RefCounted

const KEY := "mod42"

const HOST_POINTS := [
	{"at": "the steal line before a hand", "use": "Mod42Turn.quote(state, cfg)"},
	{"at": "the steal confirm (one submit; replaces Mod39Steal.steal and Mod28TheftRules.submit)", "use": "Mod42Turn.steal(state, cfg, quote)"},
	{"at": "the pick of a judged hand", "use": "Mod42Turn.pick(state, hand, uid)"},
	{"at": "save / load", "use": "Mod42Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod42Config) -> Dictionary:
	var d := Mod39Run.save(s, cfg.case_cfg)
	d[KEY] = cfg.to_dict()
	return d


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var got := Mod39Run.restore(d)
	var s: Dictionary = got[0]
	s["eye"] = bool(s.get("eye", false))
	s["hidden"] = bool(s.get("hidden", false))
	for r in s.get("turns", []):
		for k in ["hit", "eye", "insight"]:
			r[k] = bool(r[k])
		for k in ["eye", "insight"]:
			r["q"][k] = bool(r["q"][k])
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [s, Mod42Config.from({})]
	return [s, Mod42Config.from_dict(P07TrialCasework._nums(raw))]


static func round_trip(s: Dictionary, cfg: Mod42Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
