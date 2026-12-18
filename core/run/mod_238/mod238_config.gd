## MOD-238 开关：reaction.detail（反应明细记录，缺省开）。关了只停记录：施印、反应、扣层照原样。
## 写了非布尔：只停记录（invalid）。未知键原样留。
class_name Mod238Config
extends RefCounted

const KEY := "reaction.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod238Config:
	var c := Mod238Config.new()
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
