## MOD-31：存档 = 原账本文本 + mod31（开关与本层已消费的休息号）。旧档没有 mod31 = 全开、无已消费。
class_name Mod31Run
extends RefCounted

const KEY := "mod31"
const L := preload("res://core/run/faith/p07_action_ledger.gd")

const HOST_POINTS := [
	{"at": "a normal upgrade opens (the offer shown)", "use": "Mod31Ledger.open_up(state, cfg, up_id, ctx) / view_up"},
	{"at": "a card picked on the upgrade", "use": "Mod31Ledger.pick(state, cfg, up_id, card, req, ctx)"},
	{"at": "a rest settles (before the ledger's rest)", "use": "Mod31Ledger.rest(state, cfg, rec, settle_id, cancelled)"},
	{"at": "save / load", "use": "Mod31Run.save(state, cfg, rec) / Mod31Run.restore(d)"},
]


static func save(s: Dictionary, cfg: Mod31Config, rec: Dictionary) -> Dictionary:
	return {"ledger": L.to_text(s), KEY: {"cfg": cfg.to_dict(), "rests_off": (rec.get("rests_off", []) as Array).duplicate()}}


## [账本, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var s := L.from_text(String(d.get("ledger", "")))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [s, Mod31Config.from({}), Mod31Ledger.fresh_rec()]
	var m: Dictionary = raw
	var cfg := Mod31Config.from_dict(L._ints(m.get("cfg", {})) as Dictionary) if m.get("cfg") is Dictionary else Mod31Config.from({})
	var rests: Array = []
	for x in m.get("rests_off", []):
		rests.append(String(x))
	return [s, cfg, {"rests_off": rests}]


static func round_trip(s: Dictionary, cfg: Mod31Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg, rec)))
	return restore(back as Dictionary)
