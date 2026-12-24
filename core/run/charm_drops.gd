## CHARM-01：纸符从哪儿来 —— 普通搜索点和局内商店，常常一次两张。宝箱、资源点、战利品都不出。
## 随机数另起一条，不挪原来的抽取：别的东西照旧
class_name CharmDrops
extends RefCounted

## 搜一次翻到纸符的机会；开一家店摆纸符的机会
const SEARCH_CHANCE := 0.08
const SHOP_CHANCE := 0.35
## 一种字一次给几张：优良、稀有两张，史诗一张
const PAIR := 2
const EPIC := 3
## 稀有度 → 权重（优良、稀有、史诗）
const WEIGHTS: Array[float] = [0.0, 6.0, 2.5, 1.0]


## 这一次搜索翻到的：空，或者同一种字的一两张
static func in_search(node_seed: int, k: int, items: ItemDatabase) -> Array[StringName]:
	return _roll("%d:%d:charm_search" % [node_seed, k], SEARCH_CHANCE, items)


static func in_shop(node_seed: int, items: ItemDatabase) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in _roll("%d:charm_shop" % node_seed, SHOP_CHANCE, items):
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
	var ids: Array[StringName] = Charms.IDS.filter(func(id: StringName) -> bool: return items.get_def(id) != null)
	var weights: Array[float] = []
	for id in ids:
		weights.append(WEIGHTS[items.get_def(id).rarity])
	var at := MapRng.pick_index(weights, rng)
	if at < 0:
		return out
	for _i in 1 if items.get_def(ids[at]).rarity >= EPIC else PAIR:
		out.append(ids[at])
	return out
