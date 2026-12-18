## MOD-101 存读："mod101" = {cfg（开关原样）, book（成交回执，按请求号）}；仓库、包架、余额是 MetaState 的存档，本层不另存。
## 旧档没有 mod101：开关全开、空回执本。
class_name Mod101Run
extends RefCounted

const KEY := "mod101"

const HOST_POINTS := [
	{"at": "warehouse hover 「出售」 / rack 「出售」 / quick-sell strip", "use": "Mod101Sale.preview(flow, cfg, [{kind: item|bag|batch, ...}]) — read only, shows the UID set and total"},
	{"at": "player confirms", "use": "Mod101Sale.confirm(flow, cfg, book, ticket, rid)"},
	{"at": "save / load (save mod101 with meta)", "use": "Mod101Run.save / restore"},
]


static func save(cfg: Mod101Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary, legacy: Variant = {}) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod101Config.from({}, null, legacy), Mod101Sale.new_book()]
	var cfg := Mod101Config.from_dict(m["cfg"], legacy) if (m as Dictionary).get("cfg") is Dictionary else Mod101Config.from({}, null, legacy)
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	for rid in b.get("sales", {}):
		var r: Dictionary = b["sales"][rid]
		for n in ["total", "funds_before", "funds_after"]:
			r[n] = int(r[n])
		r["uids"] = (r["uids"] as Array).map(func(u: Variant) -> int: return int(u))
		for s in r["skipped"]:
			s["uid"] = int(s["uid"])
	return [cfg, b]


static func round_trip(cfg: Mod101Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))) as Dictionary)
