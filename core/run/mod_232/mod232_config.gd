## MOD-232 开关：load.detail（装载明细，缺省开）。关了只停明细（候选、未装原因）：真实装载照原编译，映射照给。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod232Config
extends RefCounted

const KEY := "load.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod232Config:
	var c := Mod232Config.new()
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
