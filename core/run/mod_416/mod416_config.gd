## MOD-416 开关：content.schema_types_detail（注册类型与实例的双向对照，缺省开）。关了只停明细：原造对象与写回照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod416Config
extends RefCounted

const KEY := "content.schema_types_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod416Config:
	var c := Mod416Config.new()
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
