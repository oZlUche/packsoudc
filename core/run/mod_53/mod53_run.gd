## MOD-53：存档 = 账本原文（P07ActionLedger.to_text）+ MOD-31 记录 + MOD-41 记录（Mod41Run.save）+ 原始配置。
## 读回不重开战、不增份。旧档没有 mod53 = 键按默认。
class_name Mod53Run
extends RefCounted

const KEY := "mod53"

const HOST_POINTS := [
	{"at": "a normal upgrade offer / pick", "use": "Mod53Seize.offer(state, cfg, up_id) / Mod53Seize.pick(state, cfg, up_id, card, req)"},
	{"at": "the fight start (copies read here, 0 included)", "use": "Mod53Seize.fight(state, cfg, {enemy, scene, req, want_rush, rush_ok})"},
	{"at": "save / load", "use": "Mod53Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod53Config) -> Dictionary:
	var L: Variant = Mod53Keys.get_script_at(Mod53Keys.LEDGER)
	var d := {"v": int(s["v"]), "save": String(s["save"]), "trip": String(s["trip"]),
		"ledger": String(L.to_text(s["ledger"])) if L != null and not (s["ledger"] as Dictionary).is_empty() else "",
		"rec31": var_to_str(s["rec31"]), KEY: cfg.to_dict()}
	d.merge(Mod41Run.save(cfg.c41, s["rec41"]))
	return d


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY)
	var cfg := Mod53Config.from_dict(Mod41Run._ints(raw) as Dictionary) if raw is Dictionary else Mod53Config.from({})
	var L: Variant = Mod53Keys.get_script_at(Mod53Keys.LEDGER)
	var text := String(d.get("ledger", ""))
	var got := Mod41Run.restore(d)
	var s := {"v": int(d.get("v", Mod53Seize.V)), "save": String(d.get("save", "")), "trip": String(d.get("trip", "")),
		"ledger": L.from_text(text) if L != null and text != "" else {}, "rec31": str_to_var(String(d.get("rec31", "{}"))),
		"rec41": got[1]}
	return [s, cfg]


static func round_trip(s: Dictionary, cfg: Mod53Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
