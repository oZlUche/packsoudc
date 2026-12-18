## MOD-137：账本存读（"mod137"：带入时的汇总、每次到达 / 耗时的饱腹收据、提醒与结束次数、重复到达）。旧档没有 = 空账本。
class_name Mod137Run
extends RefCounted

const M := preload("res://core/run/mod_137/mod137_meal.gd")

const KEY := "mod137"

const HOST_POINTS := [
	{"at": "after RunState start / load (meal module installed)", "use": "Mod137Meal.new(run, save, book).watch()"},
	{"at": "map top bar fullness and carry hint (read only)", "use": "Mod137Meal.read()"},
	{"at": "run save / load", "use": "Mod137Run.save(book) / Mod137Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var r: Dictionary = raw
	if r.get("rows") is Array:
		for e in r["rows"]:
			if e is Dictionary:
				book["rows"].append(e)
	if r.get("seen") is Dictionary:
		for k in r["seen"]:
			book["seen"][String(k)] = true
	if r.get("start") is Dictionary:
		book["start"] = (r["start"] as Dictionary).duplicate(true)
	for k in ["warns", "ends", "dups"]:
		book[k] = int(r.get(k, 0))
	return book
