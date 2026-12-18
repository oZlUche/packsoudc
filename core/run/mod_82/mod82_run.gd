## MOD-82 存读：MOD-69 的存档（原演练 + MOD-19 开关）外只多一键 "mod82"（本键开关原样）。旧档没有 mod82 = 开。
## 已选的类别在原演练持牌里，本层不另存。
class_name Mod82Run
extends RefCounted

const KEY := "mod82"

const HOST_POINTS := [
	{"at": "bag confirm: the 07P1 class row and the class weights it gives", "use": "Mod82Pref.look(state, cfg) (Mod82Pref.eff)"},
	{"at": "a walking step (a return may be judged and hit)", "use": "Mod82Pref.step(state, cfg, id, opts) (MOD-69 step inside)"},
	{"at": "07S2 one more try", "use": "Mod82Pref.again(state, cfg)"},
	{"at": "save / load", "use": "Mod82Run.save / restore"},
]


static func save(p: P07ScavengerReturnPractice, cfg: Mod82Config) -> Dictionary:
	var d := Mod69Run.save(p, cfg.c19)
	d[KEY] = cfg.to_dict()
	return d


## [演练, 配置]
static func restore(d: Dictionary) -> Array:
	var back := Mod69Run.restore(d)
	var m: Variant = d.get(KEY)
	var cfg := Mod82Config.from_dict(m) if m is Dictionary else Mod82Config.from({})
	cfg.c19 = back[1]
	return [back[0], cfg]


static func round_trip(p: P07ScavengerReturnPractice, cfg: Mod82Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(p, cfg)))
	return restore(back as Dictionary)
