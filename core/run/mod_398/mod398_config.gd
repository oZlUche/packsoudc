## MOD-398 开关：calibration.bracket_counts_detail（校准分段表逐格场数、有效数与四分位的独立重建，缺省开）。关了只停明细：原 AssumptionStats 照出表。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod398Config
extends RefCounted

const KEY := "calibration.bracket_counts_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod398Config:
	var c := Mod398Config.new()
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
