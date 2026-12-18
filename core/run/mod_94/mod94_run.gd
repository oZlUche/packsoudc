## MOD-94 存读：模拟账户（var_to_str，原 save 的写法）+ "mod94" = {cfg（三键原样：loan.plan 与交 MOD-32 的两键）, book（回执）}。
## 旧档没有 mod94 = 全开、空回执。
class_name Mod94Run
extends RefCounted

const KEY := "mod94"

const HOST_POINTS := [
	{"at": "preparation page opened (a new trip)", "use": "Mod94Layout.open(acc, cfg, book) (empty copy when new loans are off; loans in \"off\" when the plan is off)"},
	{"at": "the player drops an own bag or an own item on a cell", "use": "Mod94Layout.place(acc, db, book, uid, at, rot, {rid})"},
	{"at": "a layout button (put back, restore, undo...)", "use": "Mod94Layout.lay_step(acc, cfg, db, step, args) (MOD-32)"},
	{"at": "set out", "use": "Mod94Layout.depart(acc, cfg, db) (MOD-32); after that the original trip calls"},
	{"at": "save / load", "use": "Mod94Run.save / restore"},
]


static func save(acc: Dictionary, cfg: Mod94Config, book: Dictionary) -> Dictionary:
	return {"acc": var_to_str(acc), KEY: {"cfg": cfg.to_dict(), "book": var_to_str(book)}}


## [账户, 配置, 回执本]
static func restore(d: Dictionary) -> Array:
	var back: Variant = str_to_var(String(d.get("acc", "")))
	var acc: Dictionary = back if back is Dictionary else {}
	var m: Variant = d.get(KEY)
	var cfg := Mod94Config.from({})
	var book := Mod94Layout.new_book()
	if m is Dictionary:
		if (m as Dictionary).get("cfg") is Dictionary:
			cfg = Mod94Config.from_dict(m["cfg"])
		var b: Variant = str_to_var(String((m as Dictionary).get("book", "")))
		if b is Dictionary and (b as Dictionary).has("reqs"):
			book = b
	return [acc, cfg, book]


static func round_trip(acc: Dictionary, cfg: Mod94Config, book: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(acc, cfg, book)))
	return restore(back as Dictionary)
