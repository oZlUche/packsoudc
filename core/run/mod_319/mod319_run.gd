## MOD-319 宿主接点。只存开关（"mod319" = {cfg}）；发到地上的东西原样在 RunState.storage、池奖励冻结在节点 content 里跟存档走；明细现算，不进存档。
class_name Mod319Run
extends RefCounted

const KEY := "mod319"

const HOST_POINTS := [
	{"at": "core/run/events/outcomes/give_random_item.gd apply", "use": "只读照用：按搜索规则抽一批（SearchSession.draw_items）再按 count 截取；接线时（事件结果页、开发面板）调 Mod319Gift.look 给这一批、截了几件、谁被过滤、谁入地"},
	{"at": "core/run/events/outcomes/give_item.gd / give_pool_item.gd apply", "use": "只读：指定物（缺定义不发）与池奖励（读冻结那份，不调 ensure）"},
	{"at": "core/run/run_state.gd event_resolved 回调", "use": "只读：detail.items 逐件 UniqueItems.can_give → storage.admit → item_uids；本卡不改这段"},
	{"at": "core/run/node_events.gd choose / _event_ctx / _rng_for", "use": "原 choose 走一次；Mod319Gift.choose 只在前后量地上 UID、detail.items 与 item_uids"},
	{"at": "save / load", "use": "Mod319Run.save / restore（开关）"},
]


static func save(cfg: Mod319Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod319Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod319Config.from({})
	return Mod319Config.from(m["cfg"])
