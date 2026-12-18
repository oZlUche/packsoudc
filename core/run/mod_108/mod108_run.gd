## MOD-108 存读："mod108" = {book（每场的安置批）}；开关与破损通知账沿用 MOD-96（mod96），背包与地面是局内存档，本层不另存。
## 旧档没有 mod108：空账本（旧战斗的破损没有安置批，表现层不补造）。
class_name Mod108Run
extends RefCounted

const KEY := "mod108"

const HOST_POINTS := [
	{"at": "battle end (after the opening snapshot of MOD-96)", "use": "Mod108Place.settle(board, db, cfg96, book96, book, opening, f, applied, {ground, show, send}) instead of Mod96Commit.commit"},
	{"at": "break toast / log / ground layer drop animation", "use": "read Mod108Place.row_of(book, battle, uid) — never create items from a notice"},
	{"at": "save / load (save mod108 with mod96)", "use": "Mod108Run.save / restore; on load resend unsent notices with Mod108Place.settle (done → notify only)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: {"book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Dictionary:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("book") is Dictionary):
		return Mod108Place.new_book()
	var b: Dictionary = (m["book"] as Dictionary).duplicate(true)
	b["v"] = int(b.get("v", 1))
	b["busy"] = String(b.get("busy", ""))
	if not (b.get("done") is Dictionary):
		b["done"] = {}
	for ev in b["done"]:
		var batch: Dictionary = b["done"][ev]
		for row in batch.get("rows", []):
			for n in ["uid", "shard_uid", "ground_index"]:
				row[n] = int(row[n])
			row["at"] = (row["at"] as Array).map(func(v: Variant) -> int: return int(v))
			for side in ["before", "after"]:
				if row.get(side) is Dictionary:
					row[side]["charges"] = int(row[side].get("charges", -1))
		for it in batch.get("board", []):
			for n in ["uid", "rot", "charges", "honor"]:
				it[n] = int(it[n])
			it["at"] = (it["at"] as Array).map(func(v: Variant) -> int: return int(v))
		for it in batch.get("ground", []):
			it["uid"] = int(it["uid"])
		for k in batch.get("honor", {}):
			batch["honor"][k] = int(batch["honor"][k])
		for k in batch.get("wear", {}):
			batch["wear"][k] = (batch["wear"][k] as Array).map(func(v: Variant) -> int: return int(v))
	return b


static func round_trip(book: Dictionary) -> Dictionary:
	return restore(JSON.parse_string(JSON.stringify(save(book))) as Dictionary)
