## MOD-117：账本存读（"mod117"：请求号 → 回执）。旧档没有 = 空账本。
class_name Mod117Run
extends RefCounted

const M := preload("res://core/run/mod_117/mod117_menu.gd")

const KEY := "mod117"

const HOST_POINTS := [
	{"at": "canteen page, menu row apply key / setup screen meal page", "use": "Mod117Menu.new(flow, snap, save, book).quote(kind, i)"},
	{"at": "apply (in place of GameFlow.canteen_load_menu)", "use": "Mod117Menu.apply(ticket, req)"},
	{"at": "meta save / load", "use": "Mod117Run.save(book) / Mod117Run.restore(d)"},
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
