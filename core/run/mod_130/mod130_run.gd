## MOD-130：账本存读（"mod130"：按本趟走过的点数记的离返收据、被停下的交接）。旧档没有 = 空账本。
class_name Mod130Run
extends RefCounted

const M := preload("res://core/run/mod_130/mod130_custody.gd")

const KEY := "mod130"

const HOST_POINTS := [
	{"at": "map move on the run screen (host step)", "use": "Mod130Custody.new(run, save, book).go(to_id) instead of RunState.step_to"},
	{"at": "map markers for points holding items / ground panel (read only)", "use": "Mod130Custody.at(node) / ledger()"},
	{"at": "before save and after load", "use": "Mod130Custody.conflicts()"},
	{"at": "run save / load", "use": "Mod130Run.save(book) / Mod130Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var r: Dictionary = raw
	if r.get("moves") is Dictionary:
		for k in r["moves"]:
			if r["moves"][k] is Dictionary:
				book["moves"][String(k)] = r["moves"][k]
	if r.get("refused") is Array:
		for e in r["refused"]:
			if e is Dictionary:
				book["refused"].append(e)
	return book
