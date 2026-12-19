## MOD-391 开关：difficulty.snapshot_detail（难度快照逐层字段的类型与数值对照，缺省开）。关了只停明细：原 ResourceSnapshot 照拍照建。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod391Config
extends RefCounted

const KEY := "difficulty.snapshot_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod391Config:
	var c := Mod391Config.new()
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
