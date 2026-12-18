## MOD-110 存读："mod110" = {cfg（开关原样）, book（购买回执，按请求号，含 pending）}；集市货列、仓库、包架、余额是 MetaState 的存档。
## 旧档没有 mod110：开、空本。
class_name Mod110Run
extends RefCounted

const KEY := "mod110"

const HOST_POINTS := [
	{"at": "fixed stall item / quantity picker / loose stall cell (price tag + buy key)", "use": "Mod110Purchase.quote(flow, cfg, line) — read only, shows what lands where and the price"},
	{"at": "player confirms the purchase", "use": "Mod110Purchase.confirm(flow, cfg, book, ticket, rid); save mod110 before the original service runs"},
	{"at": "save / load (save mod110 with meta)", "use": "Mod110Run.save / restore"},
]


static func save(cfg: Mod110Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary, legacy: Variant = {}) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod110Config.from({}, null, legacy), Mod110Purchase.new_book()]
	var cfg := Mod110Config.from_dict(m["cfg"], legacy) if (m as Dictionary).get("cfg") is Dictionary else Mod110Config.from({}, null, legacy)
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("buys") is Dictionary):
		b["buys"] = {}
	for rid in b["buys"]:
		var j: Dictionary = b["buys"][rid]
		for n in ["funds", "price", "got", "funds_after"]:
			if j.has(n):
				j[n] = int(j[n])
		var line: Dictionary = j.get("line", {})
		for n in ["slot", "n"]:
			if line.has(n):
				line[n] = int(line[n])
		for it in j.get("items", []):
			for n in ["uid", "page", "rot", "index"]:
				if it.has(n):
					it[n] = int(it[n])
			if it.has("at"):
				it["at"] = (it["at"] as Array).map(func(v: Variant) -> int: return int(v))
	return [cfg, b]


static func round_trip(cfg: Mod110Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))) as Dictionary)
