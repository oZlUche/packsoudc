## MOD-283 宿主接点。只存开关（"mod283" = {cfg}）；每座已献多少原样在节点 content.altar_offered 里，跟存档走。
class_name Mod283Run
extends RefCounted

const KEY := "mod283"

const HOST_POINTS := [
	{"at": "core/run/modules/altar_module.gd offer", "use": "只读照用：献祭本身一行不改；接线时神坛屏的「献祭」先 Mod283Offer.preview 给明细，确认后 Mod283Offer.offer"},
	{"at": "core/run/modules/level_module.gd offer_at / rules().offering_cap / mult / gain", "use": "只读：每座上限、难度系数、实际经验"},
	{"at": "core/run/faith/faith_power.gd note / history、core/run/modules/commission_module.gd waiting / rows", "use": "只读：信仰记录与委托通知的对账"},
	{"at": "save / load", "use": "Mod283Run.save / restore（开关）"},
]


static func save(cfg: Mod283Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod283Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod283Config.from({})
	return Mod283Config.from(m["cfg"])
