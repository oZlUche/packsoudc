## MOD-84 存读：MOD-69 的存档（原演练 + MOD-19 开关）外只多一键 "mod84" = {cfg（两键开关原样）, book（已办回执）}。
## 旧档没有 mod84 = 两项都开、无回执。等选的批、换来拆来的件都在原演练里，本层不另存。
class_name Mod84Run
extends RefCounted

const KEY := "mod84"

const HOST_POINTS := [
	{"at": "a batch waits before it lands: what can be swapped / split", "use": "Mod84Exchange.quote(state, cfg)"},
	{"at": "the player picks swap / split / keep", "use": "Mod84Exchange.swap / split / keep(state, cfg, book, ticket)"},
	{"at": "a walking step / a walk / 07S2 one more try (a hit may wait for a choice)", "use": "Mod84Exchange.step / walk_to / walk_on / again(state, cfg, ...) (MOD-69 inside)"},
	{"at": "a forced encounter is over (a held batch may wait for a choice)", "use": "Mod84Exchange.end_encounter(state, cfg)"},
	{"at": "save / load", "use": "Mod84Run.save / restore"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod84Config, book: Dictionary) -> Dictionary:
	var d := Mod69Run.save(p, cfg.c19)
	d[KEY] = {"cfg": cfg.to_dict(), "book": book.duplicate(true)}
	return d


## [演练, 配置, 回执本]
static func restore(d: Dictionary) -> Array:
	var back := Mod69Run.restore(d)
	var m: Variant = d.get(KEY)
	var cfg := Mod84Config.from({})
	var book := Mod84Exchange.new_book()
	if m is Dictionary:
		if (m as Dictionary).get("cfg") is Dictionary:
			cfg = Mod84Config.from_dict(m["cfg"])
		if (m as Dictionary).get("book") is Dictionary and (m["book"] as Dictionary).get("reqs") is Dictionary:
			book["reqs"] = (m["book"]["reqs"] as Dictionary).duplicate(true)
	cfg.c19 = back[1]
	return [back[0], cfg, book]


static func round_trip(p: P07ScavengerReturnPractice, cfg: Mod84Config, book: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, book)))
	return restore(back as Dictionary)
