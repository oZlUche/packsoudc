## MOD-127：账本存读（"mod127"：按移动序号的回合收据、遭遇记录、重复与暂停计数）。旧档没有 = 空账本。
class_name Mod127Run
extends RefCounted

const M := preload("res://core/run/mod_127/mod127_step.gd")

const KEY := "mod127"

const HOST_POINTS := [
	{"at": "right after Mod06Run.start / Mod06Run.restore (hunters installed)", "use": "Mod127Step.new(run, cfg, save, book).install()"},
	{"at": "map hunter markers / tooltips (read only)", "use": "Mod127Step.sense()"},
	{"at": "hunter event screen before fight / flee", "use": "Mod127Step.handoff()"},
	{"at": "host pause of hunters during a run", "use": "Mod127Step.paused = true / false"},
	{"at": "run save / load", "use": "Mod127Run.save(book) / Mod127Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var r: Dictionary = raw
	if r.get("steps") is Dictionary:
		for k in r["steps"]:
			if r["steps"][k] is Dictionary:
				book["steps"][String(k)] = r["steps"][k]
	if r.get("encounters") is Array:
		for e in r["encounters"]:
			if e is Dictionary and (e as Dictionary).has("uid"):
				book["encounters"].append(e)
	book["dups"] = int(r.get("dups", 0))
	book["skipped"] = int(r.get("skipped", 0))
	return book
