## MOD-571 宿主接点。只存开关（"mod571" = {cfg}）；记录现算，不进存档；只读，不改宿主。
class_name Mod571Run
extends RefCounted

const KEY := "mod571"

const HOST_POINTS := [
	{"at": "core/run/hunters/hunter_system.gd visible_hunters", "use": "活着、有定义：VISIBLE 一直算；NEAR 在 max(near_range, 侦察距离) 以内；其余只在侦察距离 > 0 且以内"},
	{"at": "core/run/hunters/hunter_system.gd on_player_step / spawn", "use": "玩家每走一步猎手走、感知（sensed）、末尾发一次 changed"},
	{"at": "core/run/hunters/hunter_system.gd remove", "use": "只把 alive 设成 false，不发信号"},
	{"at": "core/run/run_state.gd hunters / set_module_enabled", "use": "模块关着 hunters 返回 null（retained_hunters 留着）；开关发 module_enabled_changed"},
	{"at": "ui/game/map_screen.gd 接信号", "use": "retained_hunters.changed → _refresh_hunter_marks；sensed → 日志一句（看得见才带名字）；module_enabled_changed → 也刷标记"},
	{"at": "ui/game/map_screen.gd _refresh_hunter_marks", "use": "按 hunters.visible_hunters() 写 _view.hunters = [{node, label}]；服务关 = 空"},
	{"at": "ui/game/map_screen.gd _after_move", "use": "每步落定（走完、战利品清掉）也刷一次标记"},
	{"at": "ui/game/map_screen.gd _on_node_hovered / _update_tooltip / _hunter_tip", "use": "悬停点：行动预览、侵蚀、该点看得见的猎手各一行「名字：输了会怎样」，交给浮窗 show_text；钉住的窗不被换掉"},
	{"at": "ui/map/map_view.gd hunters", "use": "画标记（按点、名字）"},
	{"at": "save / load", "use": "Mod571Run.save / restore（开关）"},
]


static func save(cfg: Mod571Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod571Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod571Config.from({})
	return Mod571Config.from(m["cfg"])
