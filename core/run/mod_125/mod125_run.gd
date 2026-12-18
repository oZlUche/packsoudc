## MOD-125：账本存读（"mod125"：请求号 → 回执；held：请求号 → 挂起的原进度）。旧档没有 = 空账本。
class_name Mod125Run
extends RefCounted

const M := preload("res://core/run/mod_125/mod125_choice.gd")

const KEY := "mod125"

const HOST_POINTS := [
	{"at": "map event dialog (event_pending)", "use": "Mod125Choice.new(run, cfg, save, book).look() / pick(view, i)"},
	{"at": "option key (in place of NodeEvents.choose)", "use": "Mod125Choice.go(ticket, req)"},
	{"at": "after a hunter fight ends on the same node", "use": "Mod125Choice.resume(req) in place of resume_held_option"},
	{"at": "run save / load", "use": "Mod125Run.save(book) / Mod125Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	var reqs: Variant = (raw as Dictionary).get("reqs")
	if reqs is Dictionary:
		for k in reqs:
			var rc: Variant = reqs[k]
			if rc is Dictionary and String((rc as Dictionary).get("save", "")) != "" and String((rc as Dictionary).get("inst", "")) != "":
				(book["reqs"] as Dictionary)[String(k)] = rc
	var held: Variant = (raw as Dictionary).get("held")
	if held is Dictionary:
		for k in held:
			if (book["reqs"] as Dictionary).has(String(k)) and held[k] is Dictionary:
				(book["held"] as Dictionary)[String(k)] = held[k]
	return book
