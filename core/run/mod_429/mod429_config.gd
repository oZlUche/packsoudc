## MOD-429 开关：combat.damage_type_detail（伤害类型内置、覆盖与回退的逐项明细，缺省开）。关了只停明细：原查表照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod429Config
extends RefCounted

const KEY := "combat.damage_type_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod429Config:
	var c := Mod429Config.new()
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
