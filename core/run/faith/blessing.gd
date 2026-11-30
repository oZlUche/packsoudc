## 赐福模板（095，作者定）：写在信仰上 —— 哪些道具能被这位神赐福、赐福版长什么样。
## 导入 / 加载时按它**派生**真实的道具定义（id = `<原 id>_<神 id>`，名字加前缀，标签加 `faith` / `faith:<神>` / `blessed`，
## 稀有度 +rarity_up，价值 ×value_mult，赐福效果来自 [member faith_bonuses]）。作者 2026-11-30：休眠时只停赐福这一层，原物品的效果照常（[method FaithState.keeps_base_layer]）
class_name Blessing
extends Resource

## 任一命中；空 = 不看标签
@export var tags: Array[StringName] = []
@export var min_cells: int = 0
@export var exact_grade: int = -1
## 只对这几件（写了就不看上面的条件）
@export var items: Array[StringName] = []
## 名字前缀：「蛮神赐福的」
@export var name_prefix: String = "赐福的"
@export var name_prefix_en: String = "Blessed "
## 赐福版多出的标签（faith / faith:<神> / blessed 自动加）
@export var add_tags: Array[StringName] = []
@export var rarity_up: int = 1
@export var value_mult: float = 1.5
## 赐福版的功能（奉着这位神就生效，作者 2026-11-30 起不分阶）
@export var faith_bonuses: Array[FaithBonus] = []


func matches(def: ItemDef) -> bool:
	if def == null:
		return false
	if not items.is_empty():
		return items.has(def.id)
	return FaithTags.item_matches(def, tags, min_cells, exact_grade)
