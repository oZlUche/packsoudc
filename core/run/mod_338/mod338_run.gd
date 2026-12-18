## MOD-338 宿主接点。只存开关（"mod338" = {cfg}）；猎手 cooldown、hunters 流计数与合成的遭遇屏原样跟存档走，明细现算，不进存档。
class_name Mod338Run
extends RefCounted

const KEY := "mod338"

const HOST_POINTS := [
	{"at": "core/run/hunters/hunter_system.gd _encounter_def", "use": "只读：遭遇屏按定义 id 合成一次、复用；Mod338Flee.look 比显示的百分比与现算的"},
	{"at": "core/run/hunters/hunter_system.gd flee / spend_vitality", "use": "原 choose → HunterFlee → flee 走一次；Mod338Flee.choose_flee 只挂收听、先看下一把随机数"},
	{"at": "core/run/node_events.gd flee_roll", "use": "只读：randf() < 概率；失败扣体力（offer_ransom 关着时不求饶）"},
	{"at": "core/run/hunters/hunter_system.gd on_player_step / check_engagement", "use": "只读：cooldown 每步 -1，> 0 不动不追不开打"},
	{"at": "core/run/run_rng.gd next / index_of", "use": "只读：hunters 流第 i 把的种子；Mod338Flee.peek 不推进计数"},
	{"at": "save / load", "use": "Mod338Run.save / restore（开关）；猎手与流计数由 RunState.to_dict / from_dict"},
]


static func save(cfg: Mod338Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod338Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod338Config.from({})
	return Mod338Config.from(m["cfg"])
