## MOD-399 开关：text.param_source_detail（说明占位键的字段来源与同名遮蔽，缺省开）。关了只停明细：原 TextParams 照填。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod399Config
extends RefCounted

const KEY := "text.param_source_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod399Config:
	var c := Mod399Config.new()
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
