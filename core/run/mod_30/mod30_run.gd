## MOD-30：演练存档多存开关（mod30）。旧档没有 = 全开。
class_name Mod30Run
extends RefCounted

const KEY := "mod30"
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const HOST_POINTS := [
	{"at": "fixed battle point page build (list / buttons)", "use": "Mod30Choice.view(snapshot, cfg) or Mod30Choice.ids(snapshot, cfg)"},
	{"at": "a button pressed: keep the intent shown with it", "use": "Mod30Choice.intent(snapshot, cfg, id)"},
	{"at": "the intent sent", "use": "Mod30Choice.check(snapshot_now, cfg, intent) then the original request"},
	{"at": "picking / tidying after a paid theft", "use": "original take / drop / tidy_done (no switch check)"},
]


static func save(p: P07ActionChoicePractice, cfg: Mod30Config) -> Dictionary:
	return {"practice": p.to_dict(), KEY: cfg.to_dict()}


## [演练, 配置]（缺 mod30 = 全开）
static func restore(d: Dictionary) -> Array:
	var p := P.from_dict(P._ints(d.get("practice", {})) as Dictionary)
	var raw: Variant = d.get(KEY)
	var cfg := Mod30Config.from_dict(P._ints(raw) as Dictionary) if raw is Dictionary else Mod30Config.from({})
	return [p, cfg]


static func round_trip(p: P07ActionChoicePractice, cfg: Mod30Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg)))
	return restore(back as Dictionary)
