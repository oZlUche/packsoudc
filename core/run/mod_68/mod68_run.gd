## MOD-68：存档 = mod68（原始开关表、已答的确认）。演练本身（物品、词条、鉴定记录、动作）由宿主原样存读。
## 旧档没有 mod68 = 全开、无已答确认。
class_name Mod68Run
extends RefCounted

const KEY := "mod68"

const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const HOST_POINTS := [
	{"at": "the appraisal page (results shown, an open refusal, the pieces 08S3 may look at)", "use": "Mod68Redraw.page(p, cfg)"},
	{"at": "a confirm on that page (appraise, keep / take, look at another, end the refusal)", "use": "Mod68Redraw.go(p, cfg, rec, q)"},
	{"at": "save / load", "use": "Mod68Run.save / restore (the practice keeps its own to_dict)"},
]


static func save(cfg: Mod68Config, rec: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "done": (rec.get("done", {}) as Dictionary).duplicate(true)}}


## [配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [Mod68Config.from({}), Mod68Redraw.fresh_rec()]
	var m: Dictionary = R.ints(raw)
	var cfg := Mod68Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod68Config.from({})
	return [cfg, {"done": m.get("done", {}) if m.get("done") is Dictionary else {}}]


static func round_trip(cfg: Mod68Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(cfg, rec)))
	return restore(back as Dictionary)
