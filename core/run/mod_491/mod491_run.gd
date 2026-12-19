## MOD-491 宿主接点。只存开关（"mod491" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod491Run
extends RefCounted

const KEY := "mod491"

const HOST_POINTS := [
	{"at": "core/loot/loot_context.gd add_drop_owned_chance / drop_mult", "use": "持有物专用定点加成每次加完就钳到 [0, 1]；倍率直接相乘"},
	{"at": "core/loot/drop_rule.gd base_of", "use": "按稀有度取基础掉率，越表钳到首尾"},
	{"at": "core/loot/drop_resolver.gd owned_chance / treasure_chance / _common_bonus", "use": "难度（负值按 0）与幸运共用；珍宝只在 treasure_modified 时吃；乘倍率后末端钳 [0, 1]"},
	{"at": "core/loot/drop_resolver.gd roll", "use": "持有物一件一掷 randf < 概率；珍宝每次 randf >= 概率跳过"},
	{"at": "save / load", "use": "Mod491Run.save / restore（开关）"},
]


static func save(cfg: Mod491Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod491Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod491Config.from({})
	return Mod491Config.from(m["cfg"])
