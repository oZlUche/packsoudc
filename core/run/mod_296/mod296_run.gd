## MOD-296 宿主接点。只存开关（"mod296" = {cfg}）；池是作者数据，明细现算，不进存档、不写节点。
class_name Mod296Run
extends RefCounted

const KEY := "mod296"

const HOST_POINTS := [
	{"at": "core/run/events/reward_pool.gd weight_of / probabilities / draw", "use": "只读照用：池与抽取一行不改；接线时（开发面板、事件编辑器）调 Mod296Pool.explain / draws 给逐行与逐次明细"},
	{"at": "core/run/events/event_rewards.gd ensure（挂起时抽、冻结）", "use": "不碰：冻结与定价归 MOD-289；本卡只在随机数副本上复演"},
	{"at": "save / load", "use": "Mod296Run.save / restore（开关）"},
]


static func save(cfg: Mod296Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod296Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod296Config.from({})
	return Mod296Config.from(m["cfg"])
