## MOD-77：喘息减损（03S3）与硬撑（03P3）各一个稳定键（L2-10 原规则 [P07BrutusLoad] loss_of / layers_after / breather_why，
## 原战斗 [P07BrutusLoadFight]）。每项还要持有对应的牌（原资格；开着也不补牌）。不屈科技与战败保险不归本表。
class_name Mod77Keys
extends RefCounted

const BREATHER := &"loss.breather"   # 03S3 喘息：预约后这一场的损失减 1
const ENDURE := &"loss.endure"       # 03P3 硬撑：存活时按实损加层，下一场低血回复

const VERSION := 1

const ORDER: Array[StringName] = [BREATHER, ENDURE]

const FILE := "res://core/run/faith/p07_brutus_load_fight.gd"

const TABLE := {
	BREATHER: {"default": true, "card": "03S3", "save": "bag preset s3 kept; read at a fight's start, locked per fight"},
	ENDURE: {"default": true, "card": "03P3", "save": "layers kept and frozen while off (no new layers, no heal)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	return ResourceLoader.exists(FILE)
