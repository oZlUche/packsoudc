## MOD-102 存读："mod102" = {cfg（开关原样）, book（分解回执，按请求号；含 pending）}；仓库、食材仓库、尘是 MetaState 的存档，本层不另存。
## 旧档没有 mod102：开关全开、空回执本。
class_name Mod102Run
extends RefCounted

const KEY := "mod102"

const HOST_POINTS := [
	{"at": "camp alchemy page: picked items / one-key picks", "use": "Mod102Alchemy.preview(flow, cfg, uids) — read only, lists each instance, skipped ones and the dust"},
	{"at": "player presses the dissolve key (after the danger prompt for guarded rows)", "use": "Mod102Alchemy.confirm(flow, cfg, book, ticket, rid, {guarded_ok}); save mod102 before the original service runs"},
	{"at": "save / load (save mod102 with meta)", "use": "Mod102Run.save / restore"},
]


static func save(cfg: Mod102Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary, legacy: Variant = {}) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod102Config.from({}, null, legacy), Mod102Alchemy.new_book()]
	var cfg := Mod102Config.from_dict(m["cfg"], legacy) if (m as Dictionary).get("cfg") is Dictionary else Mod102Config.from({}, null, legacy)
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("jobs") is Dictionary):
		b["jobs"] = {}
	for rid in b["jobs"]:
		var j: Dictionary = b["jobs"][rid]
		for n in ["count", "dust", "dust_before", "dust_after"]:
			if j.has(n):
				j[n] = int(j[n])
		j["picked"] = (j.get("picked", []) as Array).map(func(u: Variant) -> int: return int(u))
		for s in j.get("skipped", []):
			s["uid"] = int(s["uid"])
		for l in j.get("lines", []):
			for n in ["uid", "value", "one"]:
				l[n] = int(l[n])
	return [cfg, b]


static func round_trip(cfg: Mod102Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))) as Dictionary)
