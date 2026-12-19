## MOD-81：演练 + MOD-24 开关快照 + 本层请求簿（"mod81" 一键，含每笔的参数签名）一起存读。旧档没有 "mod81" = 空请求簿。
class_name Mod81Run
extends RefCounted

const KEY := "mod81"

const HOST_POINTS := [
	{"at": "before confirm / choose / adopt / keep", "use": "Mod81Star.look(p) -> ticket {map, pending}"},
	{"at": "confirm", "use": "Mod81Star.confirm(p, cfg, st, req, ticket, id, opts)"},
	{"at": "a revealed result waiting", "use": "Mod81Star.choose / adopt / keep(p, cfg, st, req, ticket)"},
	{"at": "practice save / restore", "use": "Mod81Run.save(p, cfg, st) / Mod81Run.restore(d)"},
	{"file": "core/run/faith/p07_star_reroll_practice.gd", "use": "confirm / choose / adopt / keep stay the original (run on Mod81Shadow)"},
]


static func save(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary) -> Dictionary:
	var d := Mod24Run.save(p, cfg)
	d[KEY] = {"done": (st["done"] as Dictionary).duplicate(true)}
	return d


## [practice, config, state]
static func restore(d: Dictionary) -> Array:
	var two := Mod24Run.restore(d)
	var st := Mod81Star.new_state()
	var raw: Variant = d.get(KEY, null)
	if raw is Dictionary and (raw as Dictionary).get("done") is Dictionary:
		st["done"] = Mod71Run._ints((raw as Dictionary)["done"])
	return [two[0], two[1], st]


static func round_trip(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, st)))
	return restore(parsed if parsed is Dictionary else {})
