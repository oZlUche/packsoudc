## MOD-75：演练 + 两份键配置（MOD-22 总键、本层两键，原样存配置值）+ 请求簿（"mod75" 一键）一起存读。旧档没有 = 原版全开、空请求簿。
class_name Mod75Run
extends RefCounted

const KEY := "mod75"

const HOST_POINTS := [
	{"at": "appraisal preview with 08S1 / 08S2 asks (core/run/faith/p07_appraiser_check_practice.gd appraise_look)", "use": "Mod75Draw.quote(p, cfg, uid, slot, opts)"},
	{"at": "appraisal confirm (appraise)", "use": "Mod75Draw.reveal(p, cfg, st, req, quote)"},
	{"at": "keep / take a shown result (appraise_take)", "use": "Mod75Draw.take(p, cfg, st, req, k)"},
	{"at": "settings: appraiser.prefer / appraiser.pair next to MOD-22's", "use": "Mod75Draw.cfg(m22_raw, m75_raw, dev)"},
	{"at": "practice save / restore", "use": "Mod75Run.save(p, m22_raw, m75_raw, st) / Mod75Run.restore(d)"},
]


static func save(p: P07AppraiserCheckPractice, m22: Dictionary, m75: Dictionary, st: Dictionary) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = {"m22": m22.duplicate(true), "m75": m75.duplicate(true), "done": (st["done"] as Dictionary).duplicate(true)}
	return d


## [practice, m22 raw, m75 raw, state]
static func restore(d: Dictionary) -> Array:
	var p := P07AppraiserCheckPractice.from_dict(d)
	var raw: Variant = d.get(KEY, {})
	var r: Dictionary = raw if raw is Dictionary else {}
	var m22: Dictionary = r.get("m22", {}) if r.get("m22", {}) is Dictionary else {}
	var m75: Dictionary = r.get("m75", {}) if r.get("m75", {}) is Dictionary else {}
	var st := Mod75Draw.new_state()
	if r.get("done") is Dictionary:
		st["done"] = P07AppraiserCheck.ints(r["done"])
	return [p, m22, m75, st]


static func round_trip(p: P07AppraiserCheckPractice, m22: Dictionary, m75: Dictionary, st: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, m22, m75, st)))
	return restore(parsed if parsed is Dictionary else {})
