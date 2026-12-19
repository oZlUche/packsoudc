## MOD-453 宿主接点。只存开关（"mod453" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod453Run
extends RefCounted

const KEY := "mod453"

const HOST_POINTS := [
	{"at": "core/battle/schedule_heap.gd push / pop / _less", "use": "先比时刻，再比次序键；同键时由堆的内部排布定"},
	{"at": "core/battle/combatant_runtime.gd _register / _drop_buff / owns_rule", "use": "次序键 = side × 100000 + 登记时规则表长度；掉了的 buff 规则出表"},
	{"at": "core/battle/battle_sim.gd _next_instant / _resolve_instant", "use": "先到期，再弹出已到时刻的条目；不在表里的丢弃"},
	{"at": "core/battle/rule_engine.gd fire_scheduled / _reschedule", "use": "付费、出手，按新时刻再入堆"},
	{"at": "save / load", "use": "Mod453Run.save / restore（开关）"},
]


static func save(cfg: Mod453Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod453Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod453Config.from({})
	return Mod453Config.from(m["cfg"])
