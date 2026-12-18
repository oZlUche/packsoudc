## MOD-264 宿主接点。只存开关（"mod264" = {cfg}）；长按进度不存档（原样：离开就从零重来，不新增离屏保存）。
class_name Mod264Run
extends RefCounted

const KEY := "mod264"

const HOST_POINTS := [
	{"at": "core/run/lock_hold.gd press / release / advance / can_leave / unlocked", "use": "只读照用：状态机本身一行不改"},
	{"at": "core/run/node_events.gd chest_hold_seconds / chest_rules().release_decay", "use": "只读：开锁时长与回退倍速"},
	{"at": "core/run/game_flow.gd open_chest（原开箱入口）/ leave_chest", "use": "接线时宝箱屏把按下、松手、每帧推进交给 Mod264Hold，走满后由它把原 open_chest 调一次；离开先问 Mod264Hold.leave"},
	{"at": "save / load", "use": "Mod264Run.save / restore（开关）"},
]


static func save(cfg: Mod264Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod264Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod264Config.from({})
	return Mod264Config.from(m["cfg"])
