## MOD-289 宿主接点。只存开关（"mod289" = {cfg}）；冻结的奖励原样在节点 content.rewards 里，跟存档走；明细现算，不进存档。
class_name Mod289Run
extends RefCounted

const KEY := "mod289"

const HOST_POINTS := [
	{"at": "core/run/events/event_rewards.gd freeze_all / ensure / frozen / has_frozen / params / price_of", "use": "只读照用：冻结本身一行不改；预览只读 frozen / has_frozen，不调 ensure"},
	{"at": "core/run/node_events.gd set_pending（挂起时 freeze_all）/ option_state / choose / event_resolved", "use": "挂起后事件屏先 Mod289Reward.look 给逐键明细与凭据；确认走 Mod289Reward.choose（原 choose 一次 + 对账）"},
	{"at": "core/run/events/outcomes/give_pool_item.gd / change_money.gd、conditions/can_afford.gd", "use": "只读：交付与扣款依据"},
	{"at": "save / load", "use": "Mod289Run.save / restore（开关）"},
]


static func save(cfg: Mod289Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod289Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod289Config.from({})
	return Mod289Config.from(m["cfg"])
