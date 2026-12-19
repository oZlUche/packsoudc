## MOD-431 开关：combat.axis_payment_detail（轴门槛、轴条件与扣层的逐次明细，缺省开）。关了只停明细：原战斗与扣层照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod431Config
extends RefCounted

const KEY := "combat.axis_payment_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod431Config:
	var c := Mod431Config.new()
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
