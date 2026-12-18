## MOD-225 宿主接点。只存开关（"mod225" = {cfg}）；分账本只在内存、跟着当前局（不新增钱包字段）。
## 读档：RunState 读回、LevelModule.install 装好提供者之后再 attach 一次（套当前局的提供者）。
class_name Mod225Run
extends RefCounted

const KEY := "mod225"

const HOST_POINTS := [
	{"at": "core/run/node_events.gd _pay_battle_reward (wallet.earn battle)", "use": "Mod225Income.earn(wallet, cfg, ledger, amount, &\"battle\")"},
	{"at": "core/run/events/outcomes/change_money.gd (event) / earth_heaven_perk.gd (earth)", "use": "Mod225Income.earn with the same reason"},
	{"at": "core/run/shop_session.gd shop_sell / run_state.gd save_repair", "use": "unchanged calls; covered by Mod225Income.attach (switch only, no ledger row)"},
	{"at": "core/run/modules/level_module.gd install (wallet.bonus_pct)", "use": "unchanged; call Mod225Income.attach(run.wallet, cfg) after it, on new run and after load"},
	{"at": "save / load", "use": "Mod225Run.save / restore (switch only)"},
]


static func save(cfg: Mod225Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod225Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod225Config.from({})
	return Mod225Config.from(m["cfg"])
