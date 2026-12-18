## MOD-76 存读：MOD-36 的存档（原演练 + mod36）外只多一键 "mod76"（本键开关原样）。旧档没有 mod76 = 开。
## 本键关时打的一场，演练日志那一行另记 mod76: p1_off，fights 行 p1 = 0；读回后照旧。
class_name Mod76Run
extends RefCounted

const KEY := "mod76"

const HOST_POINTS := [
	{"at": "fight preview (soup or not): the three opening parts", "use": "Mod76Mix.look(state, cfg, soup)"},
	{"at": "the fight confirm (auto opening, no popup in the fight)", "use": "Mod76Mix.fight(state, cfg, rec, {soup, row, id, look})"},
	{"at": "eating raw / soup choice (unchanged)", "use": "Mod36Soup.eat / Mod36Soup.look with cfg.c36"},
	{"at": "save / load", "use": "Mod76Run.save / restore"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod76Config, rec: Dictionary) -> Dictionary:
	var d := Mod36Run.save(p, cfg.c36, rec)
	d[KEY] = cfg.to_dict()
	return d


## [演练, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var back := Mod36Run.restore(d)
	var m: Variant = d.get(KEY)
	var cfg := Mod76Config.from_dict(m) if m is Dictionary else Mod76Config.from({})
	cfg.c36 = back[1]
	return [back[0], cfg, back[2]]


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod76Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, rec)))
	return restore(back as Dictionary)
