## MOD-210 存读："mod210" = {cfg（明细开关原样）, book（放弃回执，按请求号）}；板、包架是 MetaState 的存档。旧档没有 mod210：明细开、空本。
class_name Mod210Run
extends RefCounted

const KEY := "mod210"

const HOST_POINTS := [
	{"at": "warehouse panel discard (code path; key removed from UI)", "use": "Mod210Discard.look(meta) then confirm(meta, cfg, book, ticket, rid, {save: flow.save_meta}) in place of GameFlow.discard_board"},
	{"at": "settlement screen leave (drop_empty_board)", "use": "same look / confirm; kind = empty"},
	{"at": "departure (GameFlow.begin discards a leftover board)", "use": "unchanged: original path (not a player choice; MOD-210 adds no auto discard)"},
	{"at": "save / load (save mod210 with meta)", "use": "Mod210Run.save / restore"},
]


static func save(cfg: Mod210Config, book: Dictionary) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Array:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return [Mod210Config.from({}), Mod210Discard.new_book()]
	var cfg := Mod210Config.from_dict(m["cfg"]) if (m as Dictionary).get("cfg") is Dictionary else Mod210Config.from({})
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		for n in ["bags_n", "goods_n"]:
			r[n] = int(r.get(n, 0))
		var det: Dictionary = r.get("detail", {})
		for k in det:
			for row in det[k]:
				row["uid"] = int(row["uid"])
				row["rot"] = int(row["rot"])
				row["at"] = (row["at"] as Array).map(func(x: Variant) -> int: return int(x))
	return [cfg, b]


static func round_trip(cfg: Mod210Config, book: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, book))))
