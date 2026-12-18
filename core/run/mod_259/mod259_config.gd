## MOD-259 开关：unique.source_hint（独一道具的占用来源提示，缺省开）。关了只停来源提示：资格照查、独一限制照旧。
## 写了非布尔：只停来源提示（invalid）。未知键原样留。
class_name Mod259Config
extends RefCounted

const KEY := "unique.source_hint"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod259Config:
	var c := Mod259Config.new()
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
