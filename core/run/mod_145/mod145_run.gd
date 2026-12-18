## MOD-145：账本存读（"mod145"：holds 键 → 挂起记录，reqs 请求号 → 回执，last 最近一条）。旧档没有 = 空账本；
## 读档后宿主照原样还原旅程的 held，Mod145Arrival.watch() 把仍挂着的那条接上。
class_name Mod145Run
extends RefCounted

const KEY := "mod145"

const HOST_POINTS := [
	{"at": "run start / load, after modules are installed", "use": "Mod145Arrival.new(run, save, book).watch()"},
	{"at": "hunter fight ends and the player is free (in place of RunState.resume_arrival in poke_hunters)", "use": "Mod145Arrival.resume(req); option holds stay with NodeEvents.resume_held_option"},
	{"at": "run save / load", "use": "Mod145Run.save(book) / Mod145Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod145Arrival.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	for part in ["holds", "reqs"]:
		var src: Variant = (raw as Dictionary).get(part)
		if src is Dictionary:
			for k in src:
				if src[k] is Dictionary:
					(book[part] as Dictionary)[String(k)] = src[k]
	book["last"] = String((raw as Dictionary).get("last", ""))
	return book
