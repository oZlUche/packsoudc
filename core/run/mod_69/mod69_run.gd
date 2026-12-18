## MOD-69：存档照 MOD-19（Mod19Run：演练原文 + 开关快照），本卡不加存档字段；读回后续走只看下一合法步。
class_name Mod69Run
extends RefCounted

const HOST_POINTS := [
	{"at": "the map preview of a step (before judging)", "use": "Mod69Gate.query(practice, cfg, id) (read only)"},
	{"at": "one step / walk / resume", "use": "Mod69Gate.step / walk_to / walk_on"},
	{"at": "the practice judgement (line 1)", "use": "judge_gate = Mod69Gate.gate_of(practice, cfg)"},
	{"at": "save / load", "use": "Mod69Run.save / restore (= Mod19Run)"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	return Mod19Run.save(p, cfg)


static func restore(d: Dictionary) -> Array:
	return Mod19Run.restore(d)


static func round_trip(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(p, cfg))))
