## MOD-599 开关：map.walk_exhaustion_detail（体力耗尽时连走中止与剩余路段侵蚀预告的明细，缺省开）。关了只停明细：原连走照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod599Config
extends RefCounted

const KEY := "map.walk_exhaustion_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod599Config:
	var c := Mod599Config.new()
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
