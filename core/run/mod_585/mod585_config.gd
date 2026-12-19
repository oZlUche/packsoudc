## MOD-585 开关：map.gift_pool_detail（赠物牌候选与可抽集合核对，缺省开）。关了只停明细：抽牌、发放照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod585Config
extends RefCounted

const KEY := "map.gift_pool_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod585Config:
	var c := Mod585Config.new()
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
