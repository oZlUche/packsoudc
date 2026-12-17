## MOD-45：采集到熬汤共用一份物品记录。六个开关各归原模块：采集四项（06P3 移种、06P4 尝鲜、06S3 借地、06S4 接枝）
## 归 MOD-21（[Mod21Keys]），熬汤两项（06S1 新熬汤、06P2 新留籽）归 MOD-36。本层只把两边接到同一份
## [P07GardenerSeedPractice] 记录上：MOD-36 按文件路径载入，不在 = 熬汤三步（预览 / 开战 / 生吃）都拒（[constant WHY_ABSENT]），什么都不写。
class_name Mod45Keys
extends RefCounted

const VERSION := 1

const WHY_ABSENT := "mod45:mod36_absent"

const M36_KEYS := "res://core/run/mod_36/mod36_keys.gd"
const M36_CONFIG := "res://core/run/mod_36/mod36_config.gd"
const M36_SOUP := "res://core/run/mod_36/mod36_soup.gd"
const M36_FILES: Array[String] = [M36_KEYS, M36_CONFIG, M36_SOUP]

const SOUP := &"soup.new"
const SEED := &"seed.new"

## 键 → 归属模块与牌
const TABLE := {
	Mod21Keys.TRANSPLANT: {"mod": "MOD-21", "card": "06P3"},
	Mod21Keys.TASTE: {"mod": "MOD-21", "card": "06P4"},
	Mod21Keys.SOIL: {"mod": "MOD-21", "card": "06S3"},
	Mod21Keys.GRAFT: {"mod": "MOD-21", "card": "06S4"},
	SOUP: {"mod": "MOD-36", "card": "06S1"},
	SEED: {"mod": "MOD-36", "card": "06P2"},
}
const ORDER: Array[StringName] = [Mod21Keys.TRANSPLANT, Mod21Keys.TASTE, Mod21Keys.SOIL, Mod21Keys.GRAFT, SOUP, SEED]


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func of21(key: StringName) -> bool:
	return Mod21Keys.has(key)


static func of36(key: StringName) -> bool:
	return key == SOUP or key == SEED


## MOD-36 的三份脚本都在
static func present36() -> bool:
	for f in M36_FILES:
		if not ResourceLoader.exists(f):
			return false
	return true


## MOD-36 的脚本（不在 = null）
static func m36(path: String) -> Variant:
	if not present36():
		return null
	return load(path)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e: Dictionary = TABLE[key]
		out.append({"key": String(key), "mod": e["mod"], "card": e["card"],
			"present": Mod21Keys.present() if of21(key) else present36()})
	return out
