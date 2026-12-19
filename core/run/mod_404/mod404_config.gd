## MOD-404 开关：altar.offer_rules_detail（献祭规则逐条命中、未取整值与合计，缺省开）。关了只停明细：原 OfferingRule / FaithDef 照算。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod404Config
extends RefCounted

const KEY := "altar.offer_rules_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod404Config:
	var c := Mod404Config.new()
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
