## MOD-56：存档 = MOD-51 存档（演练 + MOD-41 记录 + 51 回执）+ MOD-53 存档（账本原文 + MOD-31 记录）+ 本层回执、战斗锁、原始配置。
## 读回不重开战、不增份、不解锁。旧档没有 mod56 = 键按默认。
class_name Mod56Run
extends RefCounted

const KEY := "mod56"

const HOST_POINTS := [
	{"at": "the pack upgrade offer / pick", "use": "Mod56Start.offer(state, cfg, up_id) / Mod56Start.pick(state, cfg, up_id, card, req)"},
	{"at": "the action page row of the ambush or the plain fight", "use": "Mod56Start.look(state, cfg, act, {rush_ok, want_rush})"},
	{"at": "the confirm and the fight start (one call, copies read here)", "use": "Mod56Start.go(state, cfg, plan, req, {scene, rush_ok})"},
	{"at": "back in the pack after the fight", "use": "Mod56Start.end(state, req)"},
	{"at": "save / load", "use": "Mod56Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod56Config) -> Dictionary:
	var d := {"v": int(s["v"]), "save": String(s["save"]), "trip": String(s["trip"]), "fights": var_to_str(s["fights"]),
		"battle": String(s["battle"]), "s51": Mod51Run.save(s["s51"], cfg.c51), KEY: cfg.to_dict()}
	var R: Variant = Mod56Keys.get_script_at(Mod56Keys.M53_RUN)
	if R != null and cfg.c53 != null and not (s["s53"] as Dictionary).is_empty():
		d["s53"] = R.save(s["s53"], cfg.c53)
	return d


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod56Config.from_dict(Mod41Run._ints(raw) as Dictionary) if raw is Dictionary else Mod56Config.from({})
	var b51: Array = Mod51Run.restore(d.get("s51", {}) as Dictionary)
	var s := {"v": int(d.get("v", Mod56Start.V)), "save": String(d.get("save", "")), "trip": String(d.get("trip", "")),
		"s51": b51[0], "s53": {}, "fights": str_to_var(String(d.get("fights", "{}"))), "battle": String(d.get("battle", ""))}
	var R: Variant = Mod56Keys.get_script_at(Mod56Keys.M53_RUN)
	if R != null and Mod56Keys.has53() and d.get("s53") is Dictionary:
		s["s53"] = (R.restore(d["s53"]) as Array)[0]
	return [s, cfg]


static func round_trip(s: Dictionary, cfg: Mod56Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
