## MOD-329 宿主接点。只存开关（"mod329" = {cfg}）；侵蚀带、钱包、体力与随机序号原样跟存档走；明细现算，不进存档。
class_name Mod329Run
extends RefCounted

const KEY := "mod329"

const HOST_POINTS := [
	{"at": "core/run/erosion/effects/erode_drain_money.gd / erode_spend_vitality.gd apply", "use": "只读照用：分层请求、抗性、余额截断一行不改；接线时（走图预览、侵蚀日志）调 Mod329Cost.plan_step 给逐效果请求、成功额与原因"},
	{"at": "core/run/erosion/erosion_field.gd on_action / settle / applied", "use": "只读：推进带、每次结算新取 erosion 流随机源、四道门；Mod329Cost.step 只连 applied 看原明细"},
	{"at": "core/run/map_travel.gd apply / wait / quote", "use": "原 step_to / wait 走一次；途经点与目的地各结算"},
	{"at": "core/run/wallet.gd / vitality.gd changed", "use": "只读流水：原因 erosion 的算侵蚀，其余另列"},
	{"at": "core/run/action_preview.gd _erosion_at", "use": "只读对照：预览的侵蚀扣费"},
	{"at": "save / load", "use": "Mod329Run.save / restore（开关）"},
]


static func save(cfg: Mod329Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod329Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod329Config.from({})
	return Mod329Config.from(m["cfg"])
