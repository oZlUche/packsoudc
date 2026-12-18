## MOD-50：存档 = 账本原文（P07ActionLedger.to_text）+ 池（Mod42Run.save）+ 本层回执、背包与原始配置。
## 读回不开新遭遇、不重掷。旧档没有 mod50 = 键按默认。
class_name Mod50Run
extends RefCounted

const KEY := "mod50"

const HOST_POINTS := [
	{"at": "the steal line before a hand", "use": "Mod50Flow.quote(state, cfg)"},
	{"at": "the steal confirm (replaces Mod42Turn.steal + P07ActionLedger.request)", "use": "Mod50Flow.steal(state, cfg, quote, write_ok)"},
	{"at": "the pick of a judged hand / done tidying", "use": "Mod50Flow.pick(state, hand, uid) / Mod50Flow.tidied(state)"},
	{"at": "normal upgrades before the encounter", "use": "Mod50Flow.open(..., picks) through Mod31Ledger"},
	{"at": "save / load", "use": "Mod50Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod50Config) -> Dictionary:
	var L: Variant = Mod50Keys.ledger()
	return {"v": int(s["v"]), "save": String(s["save"]), "trip": String(s["trip"]),
		"ledger": String(L.to_text(s["ledger"])) if L != null else "",
		"theft": Mod42Run.save(s["theft"], cfg.c42), "rec31": var_to_str(s["rec31"]),
		"receipts": var_to_str(s["receipts"]), "bag": var_to_str(s["bag"]), KEY: cfg.to_dict()}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var L: Variant = Mod50Keys.ledger()
	var got := Mod42Run.restore(d.get("theft", {}))
	var s := {"v": int(d.get("v", Mod50Flow.V)), "save": String(d.get("save", "")), "trip": String(d.get("trip", "")),
		"ledger": L.from_text(String(d.get("ledger", ""))) if L != null else {}, "theft": got[0],
		"rec31": str_to_var(String(d.get("rec31", "{}"))), "receipts": str_to_var(String(d.get("receipts", "{}"))),
		"bag": str_to_var(String(d.get("bag", "[]")))}
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [s, Mod50Config.from({})]
	return [s, Mod50Config.from_dict(P07TrialCasework._nums(raw))]


static func round_trip(s: Dictionary, cfg: Mod50Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg)))
	return restore(back as Dictionary)
