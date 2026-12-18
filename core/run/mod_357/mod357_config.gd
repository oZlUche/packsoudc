## MOD-357 开关：calibration.insight_route（撤离策略逐局复走、首次决定撤离的步数与估分、汇总分母另核的明细，缺省开）。关了只停明细：原 InsightBench 照跑。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod357Config
extends RefCounted

const KEY := "calibration.insight_route"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod357Config:
	var c := Mod357Config.new()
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
