## MOD-80：演练 + 开关（原值，坏值照存）+ 动作簿（"mod80" 一键）一起存读。每存一次修订号 +1（之后的新动作记新修订）。
## 旧档没有 "mod80"：读入时的现状作起点（from_old），起点之前一律无依据，撤销拒绝、现状保留。
class_name Mod80Run
extends RefCounted

const B := preload("res://core/run/mod_80/mod80_book.gd")

const KEY := "mod80"

const HOST_POINTS := [
	{"at": "practice search / buy / go / eat / cook / sell / fight / end_chapter", "use": "Mod80Garden.<same name>(p, cfg, st, ...)"},
	{"at": "06S3 / 06S4 preview and submit", "use": "Mod70Garden.soil_look / graft_look -> ticket; Mod80Garden.soil / graft(p, cfg, st, req, ticket)"},
	{"at": "undo / redo (instead of the practice's undone())", "use": "Mod80Garden.undo(p, st) / redo(p, st)"},
	{"at": "practice save / restore", "use": "Mod80Run.save(p, cfg, st) / Mod80Run.restore(d)"},
	{"file": "core/run/faith/p07_gardener_seed_practice.gd", "use": "replay / undone stay the original"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Dictionary:
	st["rev"] = int(st["rev"]) + 1
	var d := p.to_dict()
	d[KEY] = {"config": cfg.to_dict(), "book": st.duplicate(true)}
	return d


## [practice, config, state]
static func restore(d: Dictionary) -> Array:
	var p := P07GardenerSeedPractice.from_dict(d)
	var raw: Variant = d.get(KEY, null)
	if raw is Dictionary and (raw as Dictionary).get("book") is Dictionary:
		var c: Dictionary = (raw as Dictionary).get("config", {}) if (raw as Dictionary).get("config") is Dictionary else {}
		var keys: Dictionary = (c.get("keys", {}) as Dictionary).duplicate(true) if c.get("keys") is Dictionary else {}
		var extra: Dictionary = c.get("unknown", {}) if c.get("unknown") is Dictionary else {}
		for k in extra:
			if not keys.has(k):
				keys[k] = extra[k]
		var st: Dictionary = P07GardenerSeedPractice.ints((raw as Dictionary)["book"])
		return [p, B.config(keys), st]
	var cfg := B.config(_mod21_keys(d))
	for key in Mod21Keys.ORDER:
		if String(cfg.sources[key]) == "default":
			cfg.sources[key] = "missing"
	var old := B.open(p)
	old["from_old"] = true
	var done: Variant = (d.get("mod70", {}) as Dictionary).get("done", {}) if d.get("mod70") is Dictionary else {}
	if done is Dictionary:
		old["done"] = P07GardenerSeedPractice.ints(done)
	return [p, cfg, old]


## 旧档里 MOD-21 的开关快照（有就沿用原值）
static func _mod21_keys(d: Dictionary) -> Dictionary:
	for k in d:
		var v: Variant = d[k]
		if v is Dictionary and (v as Dictionary).get("keys") is Dictionary and String(k).begins_with("mod21"):
			return ((v as Dictionary)["keys"] as Dictionary).duplicate(true)
	return {}


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, st)))
	return restore(parsed if parsed is Dictionary else {})
