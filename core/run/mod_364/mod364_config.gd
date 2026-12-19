## MOD-364 开关：calibration.trace_family（战斗归档三份文件的独立重建、回调与滚动删旧对照的明细，缺省开）。关了只停明细：原 BattleTraceWriter 照写。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod364Config
extends RefCounted

const KEY := "calibration.trace_family"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod364Config:
	var c := Mod364Config.new()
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
