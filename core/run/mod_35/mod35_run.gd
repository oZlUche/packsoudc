## MOD-35：存档 = 原演练 + mod35（开关与已结算搜索）。旧档没有 mod35 = 全开、无结算。
class_name Mod35Run
extends RefCounted

const KEY := "mod35"
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const HOST_POINTS := [
	{"at": "an ordinary search's encounter roll", "use": "Mod35Risk.cut(state, cfg) into chance(k, cut); Mod35Risk.settle once per search id"},
	{"at": "the precheck window (preview / confirm)", "use": "Mod35Risk.check_look / check with gate.check from MOD-22"},
	{"at": "the search risk line", "use": "Mod35Risk.preview(state, cfg, k) (read only)"},
	{"at": "save / load", "use": "Mod35Run.save / restore"},
]


static func save(p: P07AppraiserCheckPractice, cfg: Mod35Config, rec: Dictionary) -> Dictionary:
	return {"practice": p.to_dict(), KEY: {"cfg": cfg.to_dict(), "searches": (rec.get("searches", {}) as Dictionary).duplicate(true)}}


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var p := P07AppraiserCheckPractice.from_dict(d.get("practice", {}))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [p, Mod35Config.from({}), Mod35Risk.fresh_rec()]
	var m: Dictionary = R.ints(raw)
	var cfg := Mod35Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod35Config.from({})
	return [p, cfg, {"searches": m.get("searches", {}) if m.get("searches") is Dictionary else {}}]


static func round_trip(p: P07AppraiserCheckPractice, cfg: Mod35Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
