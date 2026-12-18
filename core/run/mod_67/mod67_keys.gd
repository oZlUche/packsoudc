## MOD-67：路标行走的路线报价（只读，T34 路线预演同源）一个开关；改星与抵达资格接 MOD-24（Mod24Keys / Mod24Config /
## Mod24Star，按文件路径取，不在本支）。MOD-24 不在时照 L2-07 原演练，它的键记为待接（[constant WHY_ABSENT]）。
## 只用现有 L2-07 的牌号（04P2 路标、04S2 扩距），不按新版观星提案迁移。
class_name Mod67Keys
extends RefCounted

const QUOTE := &"route.quote"

const VERSION := 1
const ORDER: Array[StringName] = [QUOTE]

const FILE := "res://core/run/faith/p07_star_reroll_practice.gd"
const M24_KEYS := "res://core/run/mod_24/mod24_keys.gd"
const M24_CONFIG := "res://core/run/mod_24/mod24_config.gd"
const M24_STAR := "res://core/run/mod_24/mod24_star.gd"
const WHY_ABSENT := "mod67:mod24_absent"
## MOD-24 的键（本层不解析，原样交给它）
const M24_ORDER: Array[String] = ["reroll.start", "reroll.two", "reroll.far", "reroll.regret", "reroll.avoid",
	"arrive.hit", "arrive.marker", "arrive.shield", "arrive.exp"]

const TABLE := {
	QUOTE: {"default": true, "card": "04P2", "dep": ["MOD-24 reroll.* / arrive.marker"],
		"save": "none; a quote is read only, never saved, never charged"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func m24_present() -> bool:
	return ResourceLoader.exists(M24_KEYS) and ResourceLoader.exists(M24_CONFIG) and ResourceLoader.exists(M24_STAR)


static func m24_config() -> Variant:
	return load(M24_CONFIG) if m24_present() else null


static func m24_star() -> Variant:
	return load(M24_STAR) if m24_present() else null


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": "MOD-67", "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	for k in M24_ORDER:
		out.append({"key": k, "owner": "MOD-24", "default": true, "dep": [], "save": "MOD-24", "present": m24_present()})
	return out
