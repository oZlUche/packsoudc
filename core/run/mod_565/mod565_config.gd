## MOD-565 开关：map.arrival_order_detail（抵达动画与事件界面顺序对照，缺省开）。关了只停明细：抵达、选牌与开屏照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod565Config
extends RefCounted

const KEY := "map.arrival_order_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod565Config:
	var c := Mod565Config.new()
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
