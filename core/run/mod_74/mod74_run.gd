## MOD-74：演练 + 两份键配置（MOD-22 总键、本层两键，原样存配置值，读回重新解析）一起存读。旧档没有 "mod74" = 原版全开。
class_name Mod74Run
extends RefCounted

const KEY := "mod74"

const HOST_POINTS := [
	{"at": "precheck slot picker and range ask (core/run/faith/p07_appraiser_check_practice.gd check_look / check)", "use": "Mod74Check.options / look / check(p, cfg, uid, slots, s4)"},
	{"at": "a precheck request sent later (after a save, another step)", "use": "Mod74Check.request(p, ...) / Mod74Check.submit(p, cfg, req)"},
	{"at": "settings: two keys appraiser.check_double / appraiser.check_range next to MOD-22's", "use": "Mod74Check.cfg(m22_raw, m74_raw, dev)"},
	{"at": "practice save / restore", "use": "Mod74Run.save(p, m22_raw, m74_raw) / Mod74Run.restore(d)"},
]


static func save(p: P07AppraiserCheckPractice, m22: Dictionary, m74: Dictionary) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = {"m22": m22.duplicate(true), "m74": m74.duplicate(true)}
	return d


## [practice, m22 raw, m74 raw]
static func restore(d: Dictionary) -> Array:
	var p := P07AppraiserCheckPractice.from_dict(d)
	var raw: Variant = d.get(KEY, {})
	var r: Dictionary = raw if raw is Dictionary else {}
	var m22: Dictionary = r.get("m22", {}) if r.get("m22", {}) is Dictionary else {}
	var m74: Dictionary = r.get("m74", {}) if r.get("m74", {}) is Dictionary else {}
	return [p, m22, m74]


static func round_trip(p: P07AppraiserCheckPractice, m22: Dictionary, m74: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, m22, m74)))
	return restore(parsed if parsed is Dictionary else {})
