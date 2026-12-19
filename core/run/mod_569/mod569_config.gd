## MOD-569 开关：map.reveal_finish_detail（入局转场首帧与释放对照，缺省开）。关了只停明细：转场与进图照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod569Config
extends RefCounted

const KEY := "map.reveal_finish_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod569Config:
	var c := Mod569Config.new()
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
