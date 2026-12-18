## MOD-128：账本存读（"mod128"：推进收据、落点收据、重复 / 重放 / 重入计数、暂停顺延）。旧档没有 = 空账本。
class_name Mod128Run
extends RefCounted

const M := preload("res://core/run/mod_128/mod128_erosion.gd")

const KEY := "mod128"

const HOST_POINTS := [
	{"at": "right after Mod06Run.start / Mod06Run.restore (erosion installed)", "use": "Mod128Erosion.new(run, cfg, save, book).install()"},
	{"at": "map erosion ring / countdown to next band (read only)", "use": "Mod128Erosion.read()"},
	{"at": "node tooltip before moving (read only)", "use": "Mod128Erosion.preview(node)"},
	{"at": "host pause of erosion during a run", "use": "Mod128Erosion.paused = true / false"},
	{"at": "run save / load", "use": "Mod128Run.save(book) / Mod128Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var r: Dictionary = raw
	for k in ["acts", "settles"]:
		if r.get(k) is Dictionary:
			for key in r[k]:
				if r[k][key] is Dictionary:
					book[k][String(key)] = r[k][key]
	for k in ["dups", "replays", "reentries", "paused_actions", "shifted", "last_total", "warnings"]:
		if r.has(k):
			book[k] = int(r[k])
	return book
