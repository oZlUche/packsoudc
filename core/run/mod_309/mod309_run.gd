## MOD-309 宿主接点。只存开关（"mod309" = {cfg}）；挂起的下一事件原样在 NodeEvents.pending（{node, event, type}）里跟存档走；明细现算，不进存档。
class_name Mod309Run
extends RefCounted

const KEY := "mod309"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/next_event.gd / next_event_random.gd apply", "use": "只读照用：固定目标与按 Ids.sort 排序、非负权重的抽取一行不改；接线时（开发面板、事件日志）调 Mod309Chain.look 给逐项权重、抽数与目标"},
	{"at": "core/run/node_events.gd choose / _after_option / def_by_id / resource_variant / set_pending", "use": "原 choose 走一次；Mod309Chain.choose 只在前后量挂起内容、信号次数、点用过没有与钱物"},
	{"at": "save / load", "use": "Mod309Run.save / restore（开关）"},
]


static func save(cfg: Mod309Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod309Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod309Config.from({})
	return Mod309Config.from(m["cfg"])
