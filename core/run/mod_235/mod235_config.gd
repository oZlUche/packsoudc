## MOD-235 开关：call.source（调用来源查询，缺省开）。关了只停来源查询：战斗、调用、扣费照原样，账本不记。
## 写了非布尔：只停来源查询（invalid）。未知键原样留。
class_name Mod235Config
extends RefCounted

const KEY := "call.source"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod235Config:
	var c := Mod235Config.new()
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
