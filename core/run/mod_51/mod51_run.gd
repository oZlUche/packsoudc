## MOD-51：存档 = 演练（Mod30Run.save 的形状）+ MOD-41 记录（Mod41Run.save）+ 本层开战回执与原始配置。
## 读回不重开战、不重扣。旧档没有 mod51 = 键按默认。
class_name Mod51Run
extends RefCounted

const KEY := "mod51"

const HOST_POINTS := [
	{"at": "the action page row of the ambush", "use": "Mod51Start.look(state, cfg, \"ambush\")"},
	{"at": "the confirm and the fight start (one call)", "use": "Mod51Start.go(state, cfg, intent, req, fight_input)"},
	{"at": "save / load", "use": "Mod51Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod51Config) -> Dictionary:
	var d := {"v": int(s["v"]), "save": String(s["save"]), "trip": String(s["trip"]), "fights": var_to_str(s["fights"]),
		KEY: cfg.to_dict()}
	d.merge(Mod41Run.save(cfg.c41, s["rec41"]))
	var MR: Variant = Mod51Keys.get_script_at(Mod51Keys.M30_RUN)
	if MR != null and cfg.c30 != null and not (s["prac"] as Dictionary).is_empty():
		d["prac"] = MR.save(Mod51Start.prac(s), cfg.c30)
	return d


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod51Config.from_dict(Mod41Run._ints(raw) as Dictionary) if raw is Dictionary else Mod51Config.from({})
	var got := Mod41Run.restore(d)
	var s := {"v": int(d.get("v", Mod51Start.V)), "save": String(d.get("save", "")), "trip": String(d.get("trip", "")),
		"prac": {}, "rec41": got[1], "fights": str_to_var(String(d.get("fights", "{}")))}
	var MR: Variant = Mod51Keys.get_script_at(Mod51Keys.M30_RUN)
	if MR != null and d.get("prac") is Dictionary:
		var back: Array = MR.restore(d["prac"])
		s["prac"] = ((back[0] as Object).get("st") as Dictionary).duplicate(true)
	return [s, cfg]


static func round_trip(s: Dictionary, cfg: Mod51Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
