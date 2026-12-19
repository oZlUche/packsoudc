## MOD-592 开关：event.option_time_detail（营地物件与事件选项的实际扣时明细，缺省开）。关了只停明细：原选项照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod592Config
extends RefCounted

const KEY := "event.option_time_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod592Config:
	var c := Mod592Config.new()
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
