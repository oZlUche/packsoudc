## MOD-138：账本存读（"mod138"：请求号 → 回执）。旧档没有 = 空账本。
class_name Mod138Run
extends RefCounted

const KEY := "mod138"

const HOST_POINTS := [
	{"at": "resource point event dialog (event_pending on a resource point)", "use": "Mod138Kind.new(run, cfg, save, book).look() / pick(view, i)"},
	{"at": "option key (in place of NodeEvents.choose on a resource point)", "use": "Mod138Kind.go(ticket, req)"},
	{"at": "run save / load", "use": "Mod138Run.save(book) / Mod138Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod138Kind.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	var reqs: Variant = (raw as Dictionary).get("reqs")
	if reqs is Dictionary:
		for k in reqs:
			var rc: Variant = reqs[k]
			if rc is Dictionary and String((rc as Dictionary).get("save", "")) != "" and String((rc as Dictionary).get("sig", "")) != "":
				(book["reqs"] as Dictionary)[String(k)] = rc
	return book
