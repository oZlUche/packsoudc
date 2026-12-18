## MOD-67：存档 = mod67（原始开关表、已答的确认与每步报价对实扣的回执）。演练本身（地图、位置、路标、次数、时钟）由宿主原样存读。
## 报价只读、从不存档。旧档没有 mod67 = 全开、无已答确认。
class_name Mod67Run
extends RefCounted

const KEY := "mod67"

const HOST_POINTS := [
	{"at": "the map before a walk (route preview from where the hero stands)", "use": "Mod67Route.quote(p, cfg, path)"},
	{"at": "each confirmed step (one real step_to)", "use": "Mod67Route.step(p, cfg, rec, q)"},
	{"at": "a star change confirm", "use": "Mod67Route.change(p, cfg, rec, q)"},
	{"at": "the next chapter", "use": "Mod67Route.next_chapter(p, cfg)"},
	{"at": "save / load", "use": "Mod67Run.save / restore (the practice keeps its own to_dict)"},
]


static func save(cfg: Mod67Config, rec: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "done": (rec.get("done", {}) as Dictionary).duplicate(true)}}


## [配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [Mod67Config.from({}), Mod67Route.fresh_rec()]
	var m: Dictionary = _ints(raw)
	var cfg := Mod67Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod67Config.from({})
	return [cfg, {"done": m.get("done", {}) if m.get("done") is Dictionary else {}}]


static func round_trip(cfg: Mod67Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(cfg, rec)))
	return restore(back as Dictionary)


static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), roundf(float(v))):
		return int(roundf(float(v)))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	if v is Array:
		var arr: Array = []
		for x in v:
			arr.append(_ints(x))
		return arr
	return v
