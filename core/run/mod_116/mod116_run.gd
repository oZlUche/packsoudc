## MOD-116：账本存读（"mod116"：请求号 → 回执）。旧档没有 = 空账本。
class_name Mod116Run
extends RefCounted

const R := preload("res://core/run/mod_116/mod116_report.gd")

const KEY := "mod116"

const HOST_POINTS := [
	{"at": "commission page, hand-in window / report key", "use": "Mod116Report.new(flow, snap, save, book).quote(id, uids)"},
	{"at": "confirm (in place of GameFlow.report_commission)", "use": "Mod116Report.confirm(ticket, req); host syncs story once after ok, not on replay"},
	{"at": "meta save / load", "use": "Mod116Run.save(book) / Mod116Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := R.fresh_book()
	var raw: Variant = d.get(KEY)
	if raw is Dictionary and (raw as Dictionary).get("reqs") is Dictionary:
		for k in (raw as Dictionary)["reqs"]:
			var rc: Variant = (raw as Dictionary)["reqs"][k]
			if rc is Dictionary and String((rc as Dictionary).get("save", "")) != "" and String((rc as Dictionary).get("inst", "")) != "":
				(book["reqs"] as Dictionary)[String(k)] = rc
	return book
