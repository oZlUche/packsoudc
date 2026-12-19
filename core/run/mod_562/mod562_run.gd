## MOD-562 宿主接点。只存开关（"mod562" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod562Run
extends RefCounted

const KEY := "mod562"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate", "use": "最多 MAX_ATTEMPTS（32）次：第 i 次 rng.seed = derive_seed(根种子, i)，build；出图了再 validate；通过即返回；失败的规则累进 failure_tally"},
	{"at": "core/map/generators/ring_map_generator.gd build / validate", "use": "整图重建（铺点、骨架、高危区、连边、修补、拆交叉、类型分配、传送点）与道路、布局、类型校验；计时版覆盖两者各计时后原样调父类"},
	{"at": "save / load", "use": "Mod562Run.save / restore（开关）"},
]


static func save(cfg: Mod562Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod562Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod562Config.from({})
	return Mod562Config.from(m["cfg"])
