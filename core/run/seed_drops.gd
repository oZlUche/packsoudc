## 苗圃种子从哪儿来 —— 普通搜索点和局内商店，一次一颗。宝箱、资源点、战利品都不出。
## 随机数另起一条，不挪原来的抽取：别的东西照旧
class_name SeedDrops
extends RefCounted

## 搜一次翻到种子的机会；开一家店摆种子的机会
const SEARCH_CHANCE := 0.1
const SHOP_CHANCE := 0.35
## 稀有度 → 权重（普通、优良不用种子）
const WEIGHTS: Array[float] = [0.0, 0.0, 2.0, 1.0, 0.5]


static func in_search(node_seed: int, k: int, items: ItemDatabase) -> Array[StringName]:
	return _roll("%d:%d:nursery_seed_search" % [node_seed, k], SEARCH_CHANCE, items)


static func in_shop(node_seed: int, items: ItemDatabase) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in _roll("%d:nursery_seed_shop" % node_seed, SHOP_CHANCE, items):
		out.append(items.get_def(id))
	return out


static func _roll(key: String, chance: float, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	if items == null:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	if rng.randf() >= chance:
		return out
	var ids: Array[StringName] = []
	var weights: Array[float] = []
	for crop: StringName in Nursery.CROPS:
		var def := items.get_def(Nursery.seed_of(crop)) if Nursery.seed_of(crop) != &"" else null
		if def != null:
			ids.append(def.id)
			weights.append(WEIGHTS[def.rarity])
	var at := MapRng.pick_index(weights, rng)
	if at >= 0:
		out.append(ids[at])
	return out
