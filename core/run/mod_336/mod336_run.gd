## MOD-336 宿主接点。只存开关（"mod336" = {cfg}）；钱与体力原样在 Wallet / Vitality 里跟存档走，明细现算，不进存档。
class_name Mod336Run
extends RefCounted

const KEY := "mod336"

const HOST_POINTS := [
	{"at": "core/run/node_events.gd choose", "use": "原 choose 走一次；Mod336Order.choose 只挂收听记流水、信号时序、挂起与战败次数"},
	{"at": "core/run/events/outcomes/change_money.gd / spend_vitality.gd / restore_vitality.gd apply", "use": "只读照用：逐条收付；Mod336Order.plan 不动原物复演"},
	{"at": "core/run/events/event_context.gd detail", "use": "只读：event_resolved 带的净额（money / spent / restored），与耗时前流水比"},
	{"at": "core/run/map_travel.gd wait", "use": "只读：原地耗时（侵蚀在这里结算），损耗另列 wait_flows"},
	{"at": "core/run/wallet.gd / vitality.gd changed", "use": "只读：实际变化量"},
	{"at": "save / load", "use": "Mod336Run.save / restore（开关）"},
]


static func save(cfg: Mod336Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod336Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod336Config.from({})
	return Mod336Config.from(m["cfg"])
