## MOD-71：演练 + MOD-24 开关快照 + 本层请求簿（"mod71" 一键）一起存读。旧档没有 "mod71" = 空请求簿。
class_name Mod71Run
extends RefCounted

const KEY := "mod71"

const HOST_POINTS := [
	{"at": "star skill button, target lighting and preview (core/run/faith/p07_star_reroll_practice.gd)", "use": "Mod71Star.skill_why / query(p, cfg, id, opts) / view(p, cfg)"},
	{"at": "confirm", "use": "Mod71Star.confirm(p, cfg, st, req, id, opts)"},
	{"at": "a revealed result waiting (choose / adopt / keep)", "use": "Mod71Star.rights(p); Mod71Star.choose / adopt / keep(p, cfg, st, req)"},
	{"at": "a map step, arrival reads, chapter change", "use": "Mod71Star.step_to / reads / next_chapter(p, cfg)"},
	{"at": "practice save / restore", "use": "Mod71Run.save(p, cfg, st) / Mod71Run.restore(d)"},
]


static func save(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary) -> Dictionary:
	var d := Mod24Run.save(p, cfg)
	d[KEY] = {"done": (st["done"] as Dictionary).duplicate(true)}
	return d


## [practice, config, state]
static func restore(d: Dictionary) -> Array:
	var two := Mod24Run.restore(d)
	var st := Mod71Star.new_state()
	var raw: Variant = d.get(KEY, null)
	if raw is Dictionary and (raw as Dictionary).get("done") is Dictionary:
		st["done"] = _ints((raw as Dictionary)["done"])
	return [two[0], two[1], st]


static func round_trip(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, st)))
	return restore(parsed if parsed is Dictionary else {})


## JSON 把整数读回成浮点：请求簿里没有小数，换回整数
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
