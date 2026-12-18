## MOD-118：账本存读（"mod118"：请求号 → 回执）。旧档没有 = 空账本。
class_name Mod118Run
extends RefCounted

const M := preload("res://core/run/mod_118/mod118_extract.gd")

const KEY := "mod118"

const HOST_POINTS := [
	{"at": "map extract point dialog (request_extract hook)", "use": "Mod118Extract.new(run, save, book).look()"},
	{"at": "extract confirm (in place of calling RunState.try_extract directly)", "use": "Mod118Extract.go(ticket, req)"},
	{"at": "run save / load", "use": "Mod118Run.save(book) / Mod118Run.restore(d)"},
	{"at": "boss win", "use": "RunState.extract_after_boss stays as is (no fee entry)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if raw is Dictionary and (raw as Dictionary).get("reqs") is Dictionary:
		for k in (raw as Dictionary)["reqs"]:
			var rc: Variant = (raw as Dictionary)["reqs"][k]
			if rc is Dictionary and String((rc as Dictionary).get("save", "")) != "" and String((rc as Dictionary).get("stamp", "")) != "":
				(book["reqs"] as Dictionary)[String(k)] = rc
	return book
