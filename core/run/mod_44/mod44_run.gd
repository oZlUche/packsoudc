## MOD-44：存档 = 原演练（含求饶账）+ mod44（三键原始配置、MOD-26 结清账、求饶账、战斗起因、收据）。旧档没有 mod44 = 三键默认。
class_name Mod44Run
extends RefCounted

const KEY := "mod44"

const HOST_POINTS := [
	{"at": "the chaos line (preview / confirm / settle)", "use": "Mod44Flow.escape_look / escape / settle"},
	{"at": "the fight end (lost)", "use": "Mod44Flow.lose(state)"},
	{"at": "the ransom page", "use": "Mod44Flow.look / deal(state, cfg, quote)"},
	{"at": "save / load", "use": "Mod44Run.save / restore"},
]


static func save(st: Dictionary, cfg: Mod44Config) -> Dictionary:
	var ledger: Dictionary = st["host"].ledger if st["host"] != null else {}
	return {"practice": (st["p"] as P07EscapeOddsPractice).to_dict(), KEY: {"cfg": cfg.to_dict(), "ledger": ledger.duplicate(true),
		"books": (st["books"] as Dictionary).duplicate(true), "fights": (st["fights"] as Dictionary).duplicate(true),
		"deals": (st["deals"] as Array).duplicate(true)}}


## [状态, 配置]
static func restore(d: Dictionary) -> Array:
	var p := P07EscapeOddsPractice.new()
	p.from_dict(d["practice"])
	var raw: Variant = d.get(KEY)
	var st := {"p": p, "host": null, "books": {}, "fights": {}, "deals": []}
	if not raw is Dictionary:
		return [st, Mod44Config.from({})]
	var m: Dictionary = Mod37Run._ints(raw)
	var cfg := Mod44Config.from_dict(m.get("cfg", {}))
	st["books"] = m.get("books", {})
	st["fights"] = m.get("fights", {})
	st["deals"] = m.get("deals", [])
	for r in st["deals"]:
		for k in ["ok", "replay"]:
			r[k] = bool(r[k])
	var H: Variant = Mod44Keys.m26_host()
	if H != null:
		st["host"] = H.over(p, cfg.res26)
		var ledger: Dictionary = m.get("ledger", {})
		if not ledger.is_empty():
			st["host"].ledger = ledger
	return [st, cfg]


static func round_trip(st: Dictionary, cfg: Mod44Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(st, cfg)))
	return restore(back as Dictionary)
