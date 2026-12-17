## MOD-59：存档 = 统一求饶状态（账本 + 托盘副本 + 绑定 + 已成交）+ MOD-37 开关。读回把 JSON 整数还原。
class_name Mod59Run
extends RefCounted

const KEY := "mod59"

const HOST_POINTS := [
	{"at": "the defeat (formal fight lost)", "use": "Mod59Ransom.lose(ledger, coins)"},
	{"at": "the ransom tray (preview)", "use": "Mod59Ransom.look(state, cfg, q)"},
	{"at": "the ransom confirm / plain settle", "use": "Mod59Ransom.deal(state, cfg, q, quote, write_ok)"},
	{"at": "back out of the tray", "use": "Mod59Ransom.cancel(state)"},
	{"at": "save / load", "use": "Mod59Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod37Config) -> Dictionary:
	return {KEY: st.duplicate(true), "mod37": {"cfg": cfg.to_dict()}}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var st: Dictionary = Mod37Run._ints(d.get(KEY, {}))
	var raw: Variant = d.get("mod37")
	if not raw is Dictionary or not (raw as Dictionary).get("cfg") is Dictionary:
		return [st, Mod37Config.from({})]
	return [st, Mod37Config.from_dict(Mod37Run._ints((raw as Dictionary)["cfg"]))]


static func round_trip(st: Dictionary, cfg: Mod37Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
