## MOD-147：账本存读（"mod147"：rows 每次抵达一行，at 上次算到的点）。已见集合本身仍跟宿主的 intel_seen 存。旧档没有 = 空账本：
## 读档后 watch() 按当前点补算一次（与原「读档后站的点重算」一致）。
class_name Mod147Run
extends RefCounted

const KEY := "mod147"

const HOST_POINTS := [
	{"at": "run start / load", "use": "Mod147Intel.new(run, cfg, save, book).watch()"},
	{"at": "map node tooltip and enemy marks (in place of RunState.intel_visible)", "use": "Mod147Intel.visible(id) / enemy_of(id)"},
	{"at": "route hover (optional range hint)", "use": "Mod147Intel.preview(at)"},
	{"at": "run save / load", "use": "Mod147Run.save(book) / Mod147Run.restore(d)"},
]


static func save(book: Dictionary) -> Dictionary:
	return {KEY: book.duplicate(true)}


static func restore(d: Dictionary) -> Dictionary:
	var book := Mod147Intel.fresh_book()
	var raw: Variant = d.get(KEY)
	if not (raw is Dictionary):
		return book
	if (raw as Dictionary).get("rows") is Array:
		book["rows"] = ((raw as Dictionary)["rows"] as Array).duplicate(true)
	book["at"] = int((raw as Dictionary).get("at", -2))
	return book
