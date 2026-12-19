## MOD-570 开关：map.ring_build_cost_detail（大型环图重建各阶段耗时明细，缺省开）。关了只停明细：生成照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod570Config
extends RefCounted

const KEY := "map.ring_build_cost_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod570Config:
	var c := Mod570Config.new()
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
