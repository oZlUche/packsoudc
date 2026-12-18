## MOD-143：账本存读（"mod143"：请求号 → 回执）。旧档没有 = 空账本。
class_name Mod143Run
extends RefCounted

const KEY := "mod143"

const HOST_POINTS := [
	{"at": "rest point event dialog (rest_default pending)", "use": "Mod143Rest.new(run, cfg, save, book).view() / pick(view, i)"},
	{"at": "option key on a rest point (in place of NodeEvents.choose)", "use": "Mod143Rest.go(ticket, req)"},
	{"at": "run save / load", "use": "Mod143Run.save(book) / Mod143Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod143Rest.fresh_book()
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
