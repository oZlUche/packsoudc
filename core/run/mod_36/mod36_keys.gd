## MOD-36：花匠两张牌的新动作开关（L2-11 [P07GardenerSeedPractice] 的 soup_look / fight，T36 试摆同源）。
## soup.new = 06S1 新熬汤（关着：旧备料请求不能扣料、不能开战；普通开战与生吃照常）；
## seed.new = 06P2 新留籽（关着：不再记新的留籽，此前合法留籽照留照算，也不替玩家换料）。
## 06P3 / 06P4 / 06S3 / 06S4 的采集、尝鲜、借地、接枝资格归 MOD-21，这里不碰。
class_name Mod36Keys
extends RefCounted

const SOUP := &"soup.new"
const SEED := &"seed.new"

const VERSION := 1
const ORDER: Array[StringName] = [SOUP, SEED]

const FILE := "res://core/run/faith/p07_gardener_seed_practice.gd"

const TABLE := {
	SOUP: {"default": true, "card": "06S1", "save": "none; soups already cooked and their fights kept"},
	SEED: {"default": true, "card": "06P2", "save": "none; kinds kept before stay counted"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "default": entry(key)["default"], "card": entry(key)["card"], "save": entry(key)["save"], "present": present()})
	return out
