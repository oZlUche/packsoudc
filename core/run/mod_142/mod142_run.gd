## MOD-142：账本存读（"mod142"：请求号 → 回执；reveals：点号 → 首次揭晓记录）。旧档没有 = 空账本。
class_name Mod142Run
extends RefCounted

const KEY := "mod142"

const HOST_POINTS := [
	{"at": "map node hover / route preview of a random point", "use": "Mod142Reveal.new(run, cfg, save, book).peek(id)"},
	{"at": "step key (in place of RunState.step_to)", "use": "Mod142Reveal.go(to, req)"},
	{"at": "run save / load", "use": "Mod142Run.save(book) / Mod142Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod142Reveal.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	for part in ["reqs", "reveals"]:
		var src: Variant = (raw as Dictionary).get(part)
		if src is Dictionary:
			for k in src:
				if src[k] is Dictionary:
					(book[part] as Dictionary)[String(k)] = src[k]
	return book
