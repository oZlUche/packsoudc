## MOD-490 宿主接点。只存开关（"mod490" = {cfg}）；对照现算，不进存档；只读，不改宿主，不碰装包和来源聚合。
class_name Mod490Run
extends RefCounted

const KEY := "mod490"

const HOST_POINTS := [
	{"at": "core/loot/drop_rule.gd treasure_rarities / treasure_weight", "use": "档位按整数升序去重；权重按 str(档) 查表"},
	{"at": "core/loot/drop_resolver.gd roll（珍宝段）", "use": "每次尝试先掷概率，再抽档、取候选，空档按升序改取别档，全空记 treasure_missing"},
	{"at": "core/loot/drop_resolver.gd _pick_rarity / _pick_weighted", "use": "档权重 + rarity_bias 截零；件权重 1 + 标签 category_bias/100 截零；全零时档取最高、件改等概率"},
	{"at": "core/loot/drop_resolver.gd treasure_candidates", "use": "带珍宝标签、同档、敌人没有，按文字升序"},
	{"at": "core/map/map_rng.gd pick_index", "use": "总权重非正不掷"},
	{"at": "save / load", "use": "Mod490Run.save / restore（开关）"},
]


static func save(cfg: Mod490Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod490Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod490Config.from({})
	return Mod490Config.from(m["cfg"])
