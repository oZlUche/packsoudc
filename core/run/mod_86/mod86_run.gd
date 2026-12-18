## MOD-86：演练原文 + MOD-19 开关（照 MOD-69 / Mod19Run）+ 本层（"mod86" 一键：演出模式原值、补放簿）。
## 读回走原 restore（原 restore 会把能落的等位件补放）；读回后用 [method Mod86Place.audit] 逐件核归属，补放计入补放簿。
class_name Mod86Run
extends RefCounted

const KEY := "mod86"

const HOST_POINTS := [
	{"at": "the ground / bag view after a landing, a settle, a pick or a put", "use": "Mod86Place.placement(p) (storage only)"},
	{"at": "the landing animation of a settled batch", "use": "Mod86Place.show(p, n, mode) (normal / reduced / none)"},
	{"at": "pick / put on the ground you stand on", "use": "Mod86Place.pick / put(p, st, uid)"},
	{"at": "after load", "use": "Mod86Run.restore(d) -> [p, cfg19, st, audit]"},
	{"file": "core/run/faith/p07_scavenger_return_practice.gd", "use": "_land / _settle / land_plan stay the original"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod19Config, st: Dictionary, mode: Variant = null) -> Dictionary:
	var d := Mod69Run.save(p, cfg)
	d[KEY] = {"mode": mode, "settled": (st["settled"] as Dictionary).duplicate(true)}
	return d


## [practice, config, state, audit, mode]
static func restore(d: Dictionary) -> Array:
	var before := {}
	var rec: Variant = d.get("record", {})
	if rec is Dictionary and (rec as Dictionary).get("waiting") is Dictionary:
		for k in rec["waiting"]:
			before[String(k)] = (rec["waiting"][k] as Array).map(func(x: Variant) -> int: return int(x))
	var two := Mod69Run.restore(d)
	var p: P07ScavengerReturnPractice = two[0]
	var st := Mod86Place.new_state()
	var mode: Variant = null
	var raw: Variant = d.get(KEY, null)
	if raw is Dictionary:
		mode = (raw as Dictionary).get("mode", null)
		if (raw as Dictionary).get("settled") is Dictionary:
			for k in raw["settled"]:
				st["settled"][String(k)] = int(raw["settled"][k])
	for k in before:
		for u in before[k]:
			if Mod86Place._where_now(p, int(u)).begins_with("ground:"):
				st["settled"][str(int(u))] = int(st["settled"].get(str(int(u)), 0)) + 1
	return [p, two[1], st, Mod86Place.audit(p), mode]


static func round_trip(p: P07ScavengerReturnPractice, cfg: Mod19Config, st: Dictionary, mode: Variant = null) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(p, cfg, st, mode))))
