## MOD-638 开关：meal.revisit_credit_detail（折返时餐食消耗与进点信仰明细 + 按首次实际到达扣饱腹的隔离副本，缺省开）。关了只停本项：原餐食与信仰照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod638Config
extends RefCounted

const KEY := "meal.revisit_credit_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod638Config:
	var c := Mod638Config.new()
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
