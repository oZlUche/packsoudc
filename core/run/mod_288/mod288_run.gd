## MOD-288 宿主接点。只存开关（"mod288" = {cfg}）；事件与组名原样在节点 content.event / event_group 里，跟存档走；明细现算，不进存档。
class_name Mod288Run
extends RefCounted

const KEY := "mod288"

const HOST_POINTS := [
	{"at": "core/run/events/event_placer.gd fill / fill_groups / used_counts / pick_for", "use": "只读照用：布点本身一行不改；接线时（开发面板、生成日志）调 Mod288Quota.report 给逐组、逐点明细"},
	{"at": "core/run/node_rules.gd event_groups / event_max_per_map / events_by_type / group_pick / event_pick_for", "use": "只读：组与全图限额"},
	{"at": "core/run/node_events.gd reveal / _event_for", "use": "只读：随机点揭开与旧档踩上去现配走 Mod288Quota.reveal / recheck 先看"},
	{"at": "save / load", "use": "Mod288Run.save / restore（开关）"},
]


static func save(cfg: Mod288Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod288Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod288Config.from({})
	return Mod288Config.from(m["cfg"])
