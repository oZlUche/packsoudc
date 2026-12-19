## MOD-583 开关：map.erosion_cost_detail（一次高耗时操作跨过侵蚀预警或推进点前的代价提示与实际结算对照明细，缺省开）。
## 关了只停明细：预览、侵蚀与结算照常。写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod583Config
extends RefCounted

const KEY := "map.erosion_cost_detail"

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod583Config:
	var c := Mod583Config.new()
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
