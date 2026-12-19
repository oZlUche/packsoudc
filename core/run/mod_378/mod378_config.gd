## MOD-378 开关：run.left_goods_detail（离开节点遗留物品的分列明细，缺省开）。关了只停明细：原离开日志与按点暂存照旧。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod378Config
extends RefCounted

const KEY := "run.left_goods_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod378Config:
	var c := Mod378Config.new()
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
