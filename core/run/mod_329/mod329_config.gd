## MOD-329 开关：erosion.cost_detail（侵蚀逐层费用与实扣的明细与核对，缺省开）。关了只停明细与核对：照原 step_to / wait 直走，扣的一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod329Config
extends RefCounted

const KEY := "erosion.cost_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod329Config:
	var c := Mod329Config.new()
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
