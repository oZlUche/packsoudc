## MOD-201 存读："mod201" = {book（选点回执，按请求号；已提交的地图版本）}；地图、钱、步数是 RunState 的存档。旧档没有 mod201：空本。
class_name Mod201Run
extends RefCounted

const KEY := "mod201"

const HOST_POINTS := [
	{"at": "map screen, entry hover / pick preview", "use": "Mod201Spawn.look(run, id) — read only: per node type / fee / closing before and after"},
	{"at": "player picks the spawn", "use": "Mod201Spawn.commit(run, book, look.ticket, rid) in place of run.pick_spawn(id)"},
	{"at": "RunState.start auto_spawn (chapter)", "use": "unchanged: original pick_spawn (no player choice)"},
	{"at": "save / load (save mod201 with run)", "use": "Mod201Run.save / restore"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: {"book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Dictionary:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return Mod201Spawn.new_book()
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	for k in ["done", "maps"]:
		if not (b.get(k) is Dictionary):
			b[k] = {}
	for rid in b["done"]:
		var r: Dictionary = b["done"][rid]
		for n in ["entry", "funds", "clock", "closing"]:
			if r.has(n):
				r[n] = int(r[n])
		for row in r.get("after", []):
			for n in ["id", "fee", "closes_at"]:
				row[n] = int(row[n])
	return b


static func round_trip(book: Dictionary) -> Dictionary:
	return restore(JSON.parse_string(JSON.stringify(save(book))))
