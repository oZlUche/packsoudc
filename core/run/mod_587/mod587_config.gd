## MOD-587 开关：map.haven_local_repick_detail（覆盖失败后的局部重选对照，缺省开）。关了只停明细：原生成照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod587Config
extends RefCounted

const KEY := "map.haven_local_repick_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod587Config:
	var c := Mod587Config.new()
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
