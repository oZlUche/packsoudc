## MOD-216 存读："mod216" = {cfg（批量入口开关原样）, book（确认回执，按请求号）}；锁态在各件 state 里随原存档。旧档没有 mod216：批量开、空本。
class_name Mod216Run
extends RefCounted

const KEY := "mod216"

const HOST_POINTS := [
	{"at": "hover tip actions (warehouse panel / setup screen / inventory panel / ground)", "use": "Mod216Lock.look_one / look_same(inst, container, cfg) build the buttons (grey with why); press = confirm(container, cfg, book, ticket, rid, save)"},
	{"at": "pinned_guard", "use": "unchanged: look_one / look_same already grey a pinned item"},
	{"at": "save / load (save mod216 with meta)", "use": "Mod216Run.save / restore"},
]


static func save(cfg: Mod216Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod216Config.from({}), Mod216Lock.new_book()]
	var cfg := Mod216Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod216Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		for k in ["uids", "skipped"]:
			r[k] = (r.get(k, []) as Array).map(func(x: Variant) -> int: return int(x))
	return [cfg, b]


static func round_trip(cfg: Mod216Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
