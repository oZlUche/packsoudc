## MOD-608 开关：map.walk_stop_preview_detail（连走同时受体力、倒计时、重进节点限制时的首个停点与分段预览明细，缺省开）。
## 关了只停明细：原地图浮窗与连走照常。写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod608Config
extends RefCounted

const KEY := "map.walk_stop_preview_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod608Config:
	var c := Mod608Config.new()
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
