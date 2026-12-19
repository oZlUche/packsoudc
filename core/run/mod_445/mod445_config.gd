## MOD-445 开关：combat.bag_rule_budget_detail（包内消耗品回复倍率与每场限次的逐件对照，缺省开）。关了只停明细：原战斗照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod445Config
extends RefCounted

const KEY := "combat.bag_rule_budget_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod445Config:
	var c := Mod445Config.new()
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
