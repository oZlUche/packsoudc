## MOD-383 开关：alchemy.cap_detail（锻造成品分解尘上限的分列对照，缺省开）。关了只停明细：原 Alchemy.dust_of_one 照算。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod383Config
extends RefCounted

const KEY := "alchemy.cap_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod383Config:
	var c := Mod383Config.new()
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
