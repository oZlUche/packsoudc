## DISH-01 地方菜：饱腹期间只在走图时有用的效果（[member ItemDef.eat_road]）。
## 用掉多少记在那份饱食的 `spent` 里，跟 [FoodModule] 一起存；同时只有一道地方菜生效（吃别的就换掉）。
class_name DishRoad
extends RefCounted

## 第一次在休息点休息多回几点体力（只一次）
const REST := &"rest_vitality"
## 前几次搜索不花时间
const SEARCH := &"free_search"
## 负重上限加百分之几
const CARRY := &"carry_pct"
## 能看见的距离多几步
const SCOUT := &"scout"
## 头几步寒意不涨、根须不长（只在有这条规则的图上用得着）
const CHILL := &"chill_calm"
const ROOTS := &"root_calm"
const KEYS: Array[StringName] = [REST, SEARCH, CARRY, SCOUT, CHILL, ROOTS]
## 会用完的那几样
const COUNTED: Array[StringName] = [REST, SEARCH, CHILL, ROOTS]


static func is_dish(def: ItemDef) -> bool:
	return def != null and not def.eat_road.is_empty()


static func amount(def: ItemDef, key: StringName) -> int:
	return int(def.eat_road.get(String(key), def.eat_road.get(key, 0))) if def != null else 0


## 一份能用几次 / 几步
static func uses(def: ItemDef, key: StringName) -> int:
	var n := amount(def, key)
	return mini(1, n) if key == REST else n


## 悬浮窗「可食用」里的几行 [名称, 数值]
static func rows(def: ItemDef) -> Array:
	var out: Array = []
	for key in KEYS:
		var n := amount(def, key)
		if n > 0:
			out.append([UiText.t("dish.name_" + key), UiText.t("dish.value_" + key).replace("%d", str(n))])
	return out


## 状态栏里的几句；用完的写「用过了」
static func lines(def: ItemDef, spent: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key in KEYS:
		var n := amount(def, key)
		if n <= 0:
			continue
		if COUNTED.has(key):
			var left := uses(def, key) - int(spent.get(String(key), 0))
			if left <= 0:
				out.append(UiText.t("dish.line") % [UiText.t("dish.name_" + key), UiText.t("dish.used")])
				continue
			if key != REST:
				n = left
		out.append(UiText.t("dish.line") % [UiText.t("dish.name_" + key), UiText.t("dish.value_" + key).replace("%d", str(n))])
	return out


## 已经从哪些图撤离过，就学会那几道菜（幂等；老存档靠它补上）。返回这次新学会的
static func learn(meta: MetaState, recipes: Array) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for raw in recipes:
		var r := raw as RecipeDef
		if meta != null and r != null and r.learned_at != &"" and not meta.lore.knows_recipe(r.id) and meta.chapter_extractions_of(r.learned_at) > 0:
			meta.lore.learn_recipe(r.id)
			out.append(r)
	return out
