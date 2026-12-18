## MOD-252 开关：axis.detail（轴增减与满值转移的明细，缺省开）。关了只停明细：照原 ShiftAxis.apply 跑，层数与属性照原样。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod252Config
extends RefCounted

const KEY := "axis.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod252Config:
	var c := Mod252Config.new()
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
