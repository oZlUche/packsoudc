## MOD-209 存读："mod209" = {cfg（提示开关原样）, book（发放回执，按请求号）}；包架、已领标记、uid 计数是 MetaState 的存档。
## 旧档没有 mod209：提示开、空本；旧档已领（bag_grants）照认。
class_name Mod209Run
extends RefCounted

const KEY := "mod209"

const HOST_POINTS := [
	{"at": "setup screen, first pick of a character", "use": "Mod209Grant.grant(meta, items, cfg, book, ch.id, ch.starting_bags, rid) in place of grant_starting_bags; then save_meta"},
	{"at": "gift badge / notice (optional)", "use": "show receipt.notice when Mod209Config.notice_why() is empty; never blocks the grant"},
	{"at": "save / load (save mod209 with meta)", "use": "Mod209Run.save / restore"},
]


static func save(cfg: Mod209Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod209Config.from({}), Mod209Grant.new_book()]
	var cfg := Mod209Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod209Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		r["given"] = int(r.get("given", 0))
		r["uids"] = (r.get("uids", []) as Array).map(func(x: Variant) -> int: return int(x))
		for row in r.get("rows", []):
			row["i"] = int(row["i"])
		var no: Dictionary = r.get("notice", {})
		for k in no:
			no[k] = int(no[k])
	return [cfg, b]


static func round_trip(cfg: Mod209Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
