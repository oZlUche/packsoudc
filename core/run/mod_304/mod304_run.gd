## MOD-304 宿主接点。只存开关（"mod304" = {cfg}）；固定落点原样在节点 content.teleport_target 里、地图与旅程状态跟存档走；明细现算，不进存档。
class_name Mod304Run
extends RefCounted

const KEY := "mod304"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/teleport.gd pick / blocked_reason / apply", "use": "只读照用：选点一行不改；接线时（开发面板、事件日志）调 Mod304Teleport.look 给逐点筛选、并列集、预览点与实落点"},
	{"at": "core/run/node_events.gd option_state / choose / _after_option / _event_ctx", "use": "原 choose 走一次；Mod304Teleport.choose 只在前后量位置、行动点、首访与用过"},
	{"at": "core/run/map_travel.gd apply / quote / moved", "use": "只读：传送意图的计价与落地，由原旅程入口执行"},
	{"at": "save / load", "use": "Mod304Run.save / restore（开关）"},
]


static func save(cfg: Mod304Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod304Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod304Config.from({})
	return Mod304Config.from(m["cfg"])
