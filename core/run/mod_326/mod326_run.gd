## MOD-326 宿主接点。只存开关（"mod326" = {cfg}）；判定现算、不写节点也不进存档。
class_name Mod326Run
extends RefCounted

const KEY := "mod326"

const HOST_POINTS := [
	{"at": "core/run/events/conditions/has_item.gd check / describe", "use": "只读照用：判定与提示一行不改；接线时（事件屏灰字悬浮、开发面板）调 Mod326Cond.option 给逐件过滤、首个禁用原因与可扣件数"},
	{"at": "core/run/events/event_context.gd count_item / containers / takeable", "use": "只读：位置、原件 id / 赐福家族、标签、可交付过滤"},
	{"at": "core/run/events/event_option.gd locked_reason", "use": "只读：首个没过的条件、后果 blocked_reason"},
	{"at": "core/run/node_events.gd option_state / choose", "use": "原 option_state 对照；Mod326Cond.choose 原 choose 一次，前后量容器"},
	{"at": "save / load", "use": "Mod326Run.save / restore（开关）"},
]


static func save(cfg: Mod326Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod326Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod326Config.from({})
	return Mod326Config.from(m["cfg"])
