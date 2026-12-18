## MOD-311 宿主接点。只存开关（"mod311" = {cfg}）；物品与锁定原样在棋盘 / 地上跟存档走；明细现算，不进存档。
class_name Mod311Run
extends RefCounted

const KEY := "mod311"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/lose_item.gd preview / _choose / apply", "use": "只读照用：挑法一行不改；接线时（开发面板、事件日志）调 Mod311Loss.look 给逐件可交原因、逐轮会拿走哪一件与预告"},
	{"at": "core/run/events/event_context.gd takeable / containers", "use": "只读：锁定、独一、含包开关与棋盘 / 地上"},
	{"at": "core/run/item_pick.gd candidates / choose", "use": "只读：随机 / 最值钱 / 最不值钱，随机在副本随机数上复演"},
	{"at": "core/run/node_events.gd option_params / choose", "use": "原 choose 走一次；Mod311Loss.choose 只在前后量两处的 UID 与 items_lost"},
	{"at": "save / load", "use": "Mod311Run.save / restore（开关）"},
]


static func save(cfg: Mod311Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod311Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod311Config.from({})
	return Mod311Config.from(m["cfg"])
