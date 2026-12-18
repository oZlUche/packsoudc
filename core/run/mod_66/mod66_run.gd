## MOD-66：存档 = mod66（原始开关表、已答的确认）。演练本身（位置、遭遇、敌人、随身、余量）由宿主原样存读。
## 旧档没有 mod66 = 全开、无已答确认。
class_name Mod66Run
extends RefCounted

const KEY := "mod66"

const HOST_POINTS := [
	{"at": "the recovery page after a slip / free escape (show Challenge again, the moves, the new encounter's actions)",
		"use": "Mod66Revisit.page(p, cfg)"},
	{"at": "a confirm on that page (challenge again, walk, an action of the new encounter)", "use": "Mod66Revisit.go(p, cfg, rec, q)"},
	{"at": "save / load", "use": "Mod66Run.save / restore (the practice keeps its own to_dict)"},
]


static func save(cfg: Mod66Config, rec: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "done": (rec.get("done", {}) as Dictionary).duplicate(true)}}


## [配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [Mod66Config.from({}), Mod66Revisit.fresh_rec()]
	var m: Dictionary = P07ActionChoicePractice._ints(raw)
	var cfg := Mod66Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod66Config.from({})
	return [cfg, {"done": m.get("done", {}) if m.get("done") is Dictionary else {}}]


static func round_trip(cfg: Mod66Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(cfg, rec)))
	return restore(back as Dictionary)
