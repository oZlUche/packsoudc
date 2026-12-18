## MOD-318 宿主接点。只存开关（"mod318" = {cfg}）；箭捆余量原样在实例 state.charges、削箭这一份在节点 content.used_fletch 里跟存档走；明细现算，不进存档。
class_name Mod318Run
extends RefCounted

const KEY := "mod318"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/refill_ammo.gd apply", "use": "只读照用：逐捆补箭一行不改；接线时（开发面板、休息点日志）调 Mod318Fletch.look 给逐捆缺口、掷数、实增与余量键去留"},
	{"at": "core/meta/fletching.gd is_bundle / short_of", "use": "只读：箭捆与缺口"},
	{"at": "core/run/events/conditions/ammo_to_refill.gd / rest_part_unused.gd", "use": "只读：正式禁选（棋盘上有没满的箭、削箭这一份没用过）"},
	{"at": "core/run/node_events.gd choose / settle_rest", "use": "原 choose 走一次；Mod318Fletch.choose 只在前后量每捆余量、日志、棋盘通知与 used_fletch"},
	{"at": "save / load", "use": "Mod318Run.save / restore（开关）"},
]


static func save(cfg: Mod318Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod318Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod318Config.from({})
	return Mod318Config.from(m["cfg"])
