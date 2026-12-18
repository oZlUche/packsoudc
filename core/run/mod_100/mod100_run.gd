## MOD-100：账本存读（"mod100"：每趟的告示栏与自动接取记录、领取请求）。旧档没有 = 空账本（之后的趟照常跑）。
class_name Mod100Run
extends RefCounted

const KEY := "mod100"

const HOST_POINTS := [
	{"at": "after a run settles (in place of board_refresh)", "use": "Mod100Board.refresh(flow, snap, book, trip)"},
	{"at": "entering the base after a run (in place of sync_commissions)", "use": "Mod100Board.sync(flow, snap, book, trip)"},
	{"at": "the commission card's claim key", "use": "Mod100Board.claim(flow, snap, book, id, req)"},
	{"at": "showing the notice board", "use": "Mod100Board.view(flow) (read only)"},
	{"at": "meta save / load", "use": "Mod100Run.save(book) / Mod100Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod100Board.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	for part in ["board", "sync", "claims"]:
		var m: Variant = (raw as Dictionary).get(part)
		if m is Dictionary:
			for k in m:
				if (m as Dictionary)[k] is Dictionary:
					(book[part] as Dictionary)[String(k)] = ((m as Dictionary)[k] as Dictionary).duplicate(true)
	return book
