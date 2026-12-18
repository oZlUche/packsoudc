## MOD-89：存档 = MOD-31 存档 + "mod89"（开关原值与待领队）。旧档没有 mod89 = 开（source missing）、队空。
class_name Mod89Run
extends RefCounted

const KEY := "mod89"

const HOST_POINTS := [
	{"at": "an upgrade chance arrives (item pick, tidy, forced fight, battle start, begging, bag)", "use": "Mod89Inbox.arrive(inbox, cfg, {save, trip, source, opp, phase})"},
	{"at": "the bag view (waiting count, the next one)", "use": "Mod89Inbox.head / waiting / lock_why"},
	{"at": "claiming in the bag", "use": "Mod89Inbox.open_up / pick / skip (calls Mod31Ledger in arrival order)"},
	{"at": "save / load", "use": "Mod89Run.save(s, cfg31, rec31, inbox, cfg) / Mod89Run.restore(d)"},
]


static func save(s: Dictionary, cfg31: Mod31Config, rec31: Dictionary, ib: Dictionary, cfg: Mod89Config) -> Dictionary:
	var d := Mod31Run.save(s, cfg31, rec31)
	d[KEY] = {"cfg": cfg.raw.duplicate(true), "inbox": ib.duplicate(true)}
	return d


static func _ib(raw: Variant) -> Dictionary:
	var ib := Mod89Inbox.fresh()
	if not raw is Dictionary:
		return ib
	ib["seq"] = int((raw as Dictionary).get("seq", 0))
	for r in (raw as Dictionary).get("rows", []):
		if not r is Dictionary:
			continue
		var row: Dictionary = (r as Dictionary).duplicate(true)
		row["seq"] = int(row.get("seq", 0))
		(ib["rows"] as Array).append(row)
	return ib


## [账本, MOD-31 配置, MOD-31 记录, 待领队, 本层配置]
static func restore(d: Dictionary) -> Array:
	var three := Mod31Run.restore(d)
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		var c := Mod89Config.from({})
		c.source = "missing"
		return [three[0], three[1], three[2], Mod89Inbox.fresh(), c]
	var m: Dictionary = raw
	return [three[0], three[1], three[2], _ib(m.get("inbox")), Mod89Config.from(m.get("cfg", {}))]


static func round_trip(s: Dictionary, cfg31: Mod31Config, rec31: Dictionary, ib: Dictionary, cfg: Mod89Config) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(s, cfg31, rec31, ib, cfg))) as Dictionary)
