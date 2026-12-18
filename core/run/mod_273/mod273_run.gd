## MOD-273 宿主接点。存开关与布过的点（"mod273" = {cfg, book}）；宝箱内容本身仍在节点 content.chest 里（原样）。
class_name Mod273Run
extends RefCounted

const KEY := "mod273"

const HOST_POINTS := [
	{"at": "core/run/chest_placer.gd roll / roll_one / chest_of", "use": "只读照用：布箱那一步本身一行不改"},
	{"at": "core/run/run_state.gd 开局 ChestPlacer.roll(s.map, node_rules.chest, chapter.chest_skin)", "use": "接线时换成 Mod273Place.place_all（同样参数）"},
	{"at": "core/run/node_events.gd reveal / _arrive_chest / open_chest 里的 roll_one(node, chest_rules(), chest_skin)", "use": "接线时换成 Mod273Place.reveal；已定的读回不重抽"},
	{"at": "save / load", "use": "Mod273Run.save / restore（开关 + 布过的点）"},
]


static func save(p: Mod273Place) -> Dictionary:
	return {KEY: {"cfg": p.cfg.to_dict(), "book": p.book.duplicate(true)}}


static func restore(d: Dictionary) -> Mod273Place:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod273Place.new(Mod273Config.from({}))
	var p := Mod273Place.new(Mod273Config.from(m["cfg"]))
	var b: Variant = (m as Dictionary).get("book")
	if b is Dictionary:
		for k in b:
			var row: Variant = b[k]
			if row is Dictionary:
				p.book[String(k)] = {"id": int(row.get("id", -1)), "seed": int(row.get("seed", 0)), "rarity": int(row.get("rarity", 0)),
					"skin": String(row.get("skin", "")), "via": String(row.get("via", ""))}
	return p
