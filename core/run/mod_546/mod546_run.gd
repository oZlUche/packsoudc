## MOD-546 宿主接点。只存开关（"mod546" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod546Run
extends RefCounted

const KEY := "mod546"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate", "use": "最多 MAX_ATTEMPTS（32）次：第 i 次 rng.seed = derive_seed(根种子, i)，build；空图记 build 失败（带 build_note），否则 validate；通过即返回；失败的规则累进 failure_tally；用尽 push_error 返回空"},
	{"at": "core/map/map_generator.gd derive_seed", "use": "hash(「根种子:第几次」)"},
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "铺点、骨架、换乘、高危区、连边、隔离、补连、救孤点、接孤岛、拆弧、拆交叉；中途失败返回空；之后 RingTypeAssigner.assign 分配类型，失败时 build_note = 类型分配失败：…；再加传送点"},
	{"at": "core/map/generators/ring_map_generator.gd validate / ring_type_assigner.gd 类型校验", "use": "道路与布局规则，再加类型规则：配额（quota）、步数覆盖（coverage，每种喘气处一条）、高危区不放喘气处（haven）等"},
	{"at": "save / load", "use": "Mod546Run.save / restore（开关）"},
]


static func save(cfg: Mod546Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod546Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod546Config.from({})
	return Mod546Config.from(m["cfg"])
