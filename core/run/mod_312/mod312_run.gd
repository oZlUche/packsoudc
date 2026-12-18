## MOD-312 宿主接点。只存开关（"mod312" = {cfg}）；改过的类型原样在节点 content.resolved_type 里、敌人与事件在节点内容里跟存档走；明细现算，不进存档。
class_name Mod312Run
extends RefCounted

const KEY := "mod312"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/change_node_type.gd apply", "use": "只读照用：事件内改型一行不改；接线时（开发面板、事件日志）调 Mod312Retype.look 给新类型、旧内容去留与后续真正采用的类型"},
	{"at": "core/run/node_events.gd choose / _after_option / _proceed / _battle_at", "use": "原 choose 走一次；Mod312Retype.choose 只在前后量节点内容、信号次序与挂战内容"},
	{"at": "core/run/node_events.gd retype / _enemy_for / _event_for", "use": "直接改造（神坛）：Mod312Retype.preview_retype 在节点副本上照算，Mod312Retype.retype 原 retype 一次后核"},
	{"at": "save / load", "use": "Mod312Run.save / restore（开关）"},
]


static func save(cfg: Mod312Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod312Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod312Config.from({})
	return Mod312Config.from(m["cfg"])
