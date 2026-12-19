## MOD-491 开关：loot.drop_chance_detail（两种掉率逐步数值与真实判定对照，缺省开）。关了只停明细：原掉落照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod491Config
extends RefCounted

const KEY := "loot.drop_chance_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod491Config:
	var c := Mod491Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


func why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return raw.duplicate(true)
