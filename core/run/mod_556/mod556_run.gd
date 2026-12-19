## MOD-556 宿主接点。只存开关（"mod556" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod556Run
extends RefCounted

const KEY := "mod556"

const HOST_POINTS := [
	{"at": "core/run/run_state.gd start", "use": "PaidExtracts.mark（按 tier 挑收费出口，fee 50）；倒计时模块装上后 mark_closing（离出生点最近的免费撤离点 closes_at = 倒计时的一半）"},
	{"at": "core/run/run_state.gd pick_spawn / step_to", "use": "挑定入口；step_to 在待打（pending_battle）或 pending_ransom 时拒走，不看撤离点关没关"},
	{"at": "core/run/map_travel.gd apply / quote", "use": "每步行动点 = 边的 action_cost × 负重倍数（熟门熟路的免费步为 0），记进 clock.total"},
	{"at": "core/run/modules/countdown_module.gd left / spent_at / extract_closed", "use": "剩余 = limit - 累计 ×（100 + 难度多扣）/ 100；剩余 不超过 closes_at 即关"},
	{"at": "core/run/run_state.gd try_extract / node_events.gd pay_extract_fee", "use": "不在撤离点、已关、付不起都返回 false；付得起就扣费撤离"},
	{"at": "core/run/game_flow.gd", "use": "正式游戏 pause_before_battle = true（开打前先停）"},
	{"at": "save / load", "use": "Mod556Run.save / restore（开关）"},
]


static func save(cfg: Mod556Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod556Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod556Config.from({})
	return Mod556Config.from(m["cfg"])
