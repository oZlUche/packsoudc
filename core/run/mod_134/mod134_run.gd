## MOD-134：账本存读（"mod134"：按来源的授予 / 移除回执、变化行、到期与被拒记录）。旧档没有 = 空账本。
class_name Mod134Run
extends RefCounted

const M := preload("res://core/run/mod_134/mod134_buffs.gd")

const KEY := "mod134"

const HOST_POINTS := [
	{"at": "after RunState start / load (buff module installed)", "use": "Mod134Buffs.new(run, save, book).watch()"},
	{"at": "event outcome that grants or removes a map buff", "use": "Mod134Buffs.grant(source, id) / remove(source, id), source = event instance + option + index"},
	{"at": "map buff bar (read only)", "use": "Mod134Buffs.read()"},
	{"at": "run save / load", "use": "Mod134Run.save(book) / Mod134Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return book
	var r: Dictionary = raw
	for k in ["grants", "removes"]:
		if r.get(k) is Dictionary:
			for src in r[k]:
				if r[k][src] is Dictionary:
					book[k][String(src)] = r[k][src]
	for k in ["rows", "expired", "refused"]:
		if r.get(k) is Array:
			for e in r[k]:
				if e is Dictionary:
					book[k].append(e)
	return book
