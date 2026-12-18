## MOD-126：账本存读（"mod126"：本趟 → 真实带入价值与开局预览）。旧档没有 = 空账本（真实值记为未知）。
class_name Mod126Run
extends RefCounted

const M := preload("res://core/run/mod_126/mod126_clock.gd")

const KEY := "mod126"

const HOST_POINTS := [
	{"at": "departure screen, carry summary", "use": "Mod126Clock.preview(chapter, scale, real carry value, cfg)"},
	{"at": "right after Mod06Run.start", "use": "Mod126Clock.new(run, cfg, save, book).bind(real, preview)"},
	{"at": "map top bar / extract dialog (read only)", "use": "Mod126Clock.read() / check()"},
	{"at": "run save / load", "use": "Mod126Run.save(book) / Mod126Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := M.fresh_book()
	var raw: Variant = d.get(KEY)
	if raw is Dictionary and (raw as Dictionary).get("trips") is Dictionary:
		for k in (raw as Dictionary)["trips"]:
			var row: Variant = (raw as Dictionary)["trips"][k]
			if row is Dictionary and (row as Dictionary).get("preview") is Dictionary and (row as Dictionary).has("real"):
				(book["trips"] as Dictionary)[String(k)] = row
	return book
