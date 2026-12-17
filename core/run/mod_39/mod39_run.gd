## MOD-39：存档 = 本层状态（原池走 L2-15 自己的文字形式）+ 开关。旧档没有 mod39 = 全开。
class_name Mod39Run
extends RefCounted

const KEY := "mod39"
const P := preload("res://core/run/faith/p07_theft_pool.gd")

const HOST_POINTS := [
	{"at": "the steal line before a hand (quote)", "use": "Mod39Steal.quote(state, cfg)"},
	{"at": "the steal confirm", "use": "Mod39Steal.steal(state, cfg, quote)"},
	{"at": "the L1-17 read", "use": "Mod39Steal.snapshot(state, cfg)"},
	{"at": "save / load", "use": "Mod39Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod39Config) -> Dictionary:
	var others := {}
	for k in s["others"]:
		others[k] = P.to_text(s["others"][k])
	var rest := s.duplicate(true)
	rest.erase("pool")
	rest.erase("others")
	return {"pool": P.to_text(s["pool"]), "others": others, "rest": rest, KEY: {"cfg": cfg.to_dict()}}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var s: Dictionary = P07TrialCasework._nums(d.get("rest", {}))
	for k in ["insight"]:
		s[k] = bool(s.get(k, false))
	for r in s.get("receipts", []):
		r["hit"] = bool(r["hit"])
		r["insight"] = bool(r["insight"])
	if (s.get("q", {}) as Dictionary).has("eye"):
		s["q"]["eye"] = bool(s["q"]["eye"])
		s["q"]["insight"] = bool(s["q"]["insight"])
	s["pool"] = P.from_text(String(d.get("pool", "")))
	var others := {}
	for k in d.get("others", {}):
		others[String(k)] = P.from_text(String(d["others"][k]))
	s["others"] = others
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary or not (raw as Dictionary).get("cfg") is Dictionary:
		return [s, Mod39Config.from({})]
	return [s, Mod39Config.from_dict(P07TrialCasework._nums((raw as Dictionary)["cfg"]))]


static func round_trip(s: Dictionary, cfg: Mod39Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
