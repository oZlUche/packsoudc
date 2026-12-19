## MOD-498 宿主接点。只存开关（"mod498" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod498Run
extends RefCounted

const KEY := "mod498"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate", "use": "至多 maxi(1, attempts) 轮；每轮清空 build_note、换种子 build；空图记 build 失败；首个通过即返回；用尽报错返回空"},
	{"at": "core/map/map_generator.gd derive_seed", "use": "第 i 轮种子 = hash(\"基础:i\")，可单独复现"},
	{"at": "core/map/map_validation.gd tally / to_text", "use": "按规则数条数并累计进 failure_tally；说明只列前 6 条，余下写「另有 N 条」"},
	{"at": "core/map/map_generator_registry.gd create + 章节 map_source", "use": "正式生成器（沙漏、环形）独立重放命中的那轮 build 和 validate"},
	{"at": "save / load", "use": "Mod498Run.save / restore（开关）"},
]


static func save(cfg: Mod498Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod498Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod498Config.from({})
	return Mod498Config.from(m["cfg"])
