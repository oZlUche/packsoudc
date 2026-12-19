## MOD-452 宿主接点。只存开关（"mod452" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod452Run
extends RefCounted

const KEY := "mod452"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd give_mult_of / bag_fx_of", "use": "给出者整件所在、而且对口的包的外送倍率；跨包 / 不对口 / 无包 = 1"},
	{"at": "core/battle/compiler.gd scaled_mod", "use": "倍率 1 原样，否则拷一份量 × 倍率"},
	{"at": "core/battle/compiler.gd _apply_adjacency（增益格、受益格、供给）", "use": "增益与供给按给出者倍率；受益按点亮件数，不看包；规则原样挂"},
	{"at": "core/battle/compiler.gd load_assignments", "use": "晶石归哪把法杖"},
	{"at": "save / load", "use": "Mod452Run.save / restore（开关）"},
]


static func save(cfg: Mod452Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod452Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod452Config.from({})
	return Mod452Config.from(m["cfg"])
