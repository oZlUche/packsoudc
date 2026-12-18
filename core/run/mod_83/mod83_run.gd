## MOD-83 存读：MOD-69 的存档（原演练 + MOD-19 开关）外只多一键 "mod83" = {cfg（本键开关原样）, book（本层的账）}。
## 旧档没有 mod83 = 开、空账。存份本身（stored / count / redeemed）在原演练 record.p2 里，本层不另存。
class_name Mod83Run
extends RefCounted

const KEY := "mod83"

const HOST_POINTS := [
	{"at": "bag confirm: the 07P2 row (stored, misses to the next one, redeemed this chapter, frozen)", "use": "Mod83Reserve.look(state, cfg, book)"},
	{"at": "a walking step / a walk (a return may be judged, missed or hit)", "use": "Mod83Reserve.step / walk_to / walk_on(state, cfg, book, ...) (MOD-69 inside)"},
	{"at": "07S2 one more try / let it be", "use": "Mod83Reserve.again / pass_again(state, cfg, book)"},
	{"at": "a forced encounter is over", "use": "Mod83Reserve.end_encounter(state, cfg, book)"},
	{"at": "chapter end", "use": "Mod83Reserve.next_chapter(state, cfg, book)"},
	{"at": "save / load", "use": "Mod83Run.save / restore"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary) -> Dictionary:
	var d := Mod69Run.save(p, cfg.c19)
	d[KEY] = {"cfg": cfg.to_dict(), "book": book.duplicate(true)}
	return d


## [演练, 配置, 账]
static func restore(d: Dictionary) -> Array:
	var back := Mod69Run.restore(d)
	var m: Variant = d.get(KEY)
	var cfg := Mod83Config.from({})
	var book := Mod83Reserve.new_book()
	if m is Dictionary:
		if (m as Dictionary).get("cfg") is Dictionary:
			cfg = Mod83Config.from_dict(m["cfg"])
		if (m as Dictionary).get("book") is Dictionary:
			book = _book((m as Dictionary)["book"])
	cfg.c19 = back[1]
	return [back[0], cfg, book]


## JSON 读回：数字变浮点，行里 chapter / node / uid 还原成整数
static func _book(b: Dictionary) -> Dictionary:
	var out := Mod83Reserve.new_book(String(b.get("trip", "t1")))
	for r in b.get("rows", []):
		var row: Dictionary = (r as Dictionary).duplicate(true)
		for k in ["chapter", "node", "uid"]:
			if row.has(k):
				row[k] = int(row[k])
		(out["rows"] as Array).append(row)
	out["keys"] = (b.get("keys", {}) as Dictionary).duplicate(true)
	out["reqs"] = (b.get("reqs", {}) as Dictionary).duplicate(true)
	return out


static func round_trip(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, book)))
	return restore(back as Dictionary)
