## MOD-313 宿主接点。只存开关（"mod313" = {cfg}）；暂离记号原样在节点 content.revisit_event、事件身份在 content.event、点状态跟存档走；明细现算，不进存档。
class_name Mod313Run
extends RefCounted

const KEY := "mod313"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/revisit_later.gd apply", "use": "只读照用：先回地图一行不改；接线时（开发面板、事件日志）调 Mod313Gate.look / back 给暂离后会怎样、回来走哪条路"},
	{"at": "core/run/node_events.gd choose / _after_option / handle / _event_for", "use": "原 choose 走一次；Mod313Gate.choose 只在前后量记号、点状态、挂起与钱物"},
	{"at": "core/run/run_state.gd step_to / _leave_current / _after_move / _on_arrive / _arrived_again", "use": "原 step_to 走一次；Mod313Gate.step 只在前后量走的是首访还是再访、记号清没清、弹没弹"},
	{"at": "core/run/game_flow.gd reopen_node / _reopen_entry", "use": "只读：站着重开（原地收起界面）与本卡分开，不走"},
	{"at": "save / load", "use": "Mod313Run.save / restore（开关）"},
]


static func save(cfg: Mod313Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod313Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod313Config.from({})
	return Mod313Config.from(m["cfg"])
