## MOD-63：存档照 MOD-57（Mod57Run：MOD-50 账本原文、池、MOD-31 记录、回执、配置），本卡不加存档字段。
class_name Mod63Run
extends RefCounted

const HOST_POINTS := [
	{"at": "the action page / steal / pick / tidy / fight end / next enemy", "use": "Mod63Growth.look / go / take / tidied / battle_over / face (MOD-57)"},
	{"at": "the pack upgrade (offer / pick / skip)", "use": "Mod63Growth.offer / pick / skip"},
	{"at": "a rest settlement", "use": "Mod63Growth.rest(state, cfg, settle_id, cancelled, write_ok)"},
	{"at": "save / load", "use": "Mod63Run.save / restore (= Mod57Run)"},
]


static func save(s: Dictionary, cfg: Mod57Config) -> Dictionary:
	return Mod57Run.save(s, cfg)


static func restore(d: Dictionary) -> Array:
	return Mod57Run.restore(d)


static func round_trip(s: Dictionary, cfg: Mod57Config) -> Array:
	return Mod57Run.round_trip(s, cfg)
