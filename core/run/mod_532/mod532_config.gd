## MOD-532 开关：map.haven_coverage_detail（休息与商店步数覆盖补位对照，缺省开）。关了只停明细：原类型分配与生成照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod532Config
extends RefCounted

const KEY := "map.haven_coverage_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod532Config:
	var c := Mod532Config.new()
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
