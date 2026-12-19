## MOD-492 宿主接点。只存开关（"mod492" = {cfg}）；对照现算，不进存档；只读，不改宿主；只查抽取，去向沿用 MOD-189。
class_name Mod492Run
extends RefCounted

const KEY := "mod492"

const HOST_POINTS := [
	{"at": "core/loot/drop_rule.gd bounty_rarities / bounty_weight", "use": "按点类取配置；档位键转整数升序（不去重）；权重按 str(档) 查"},
	{"at": "core/loot/drop_resolver.gd bounty_candidates", "use": "能随机出现的同档件，去掉包、金银、归神手写件；素材与零件只留白名单里的；按文字升序"},
	{"at": "core/loot/drop_resolver.gd bounty_pick", "use": "空档与非正权重跳过；按档加权、档内等机会、有放回；没配返回空、配了全空报错返回空"},
	{"at": "save / load", "use": "Mod492Run.save / restore（开关）"},
]


static func save(cfg: Mod492Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod492Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod492Config.from({})
	return Mod492Config.from(m["cfg"])
