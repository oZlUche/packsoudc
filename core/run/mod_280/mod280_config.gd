## MOD-280 开关：zone.gate_detail（高危区逐区明细，缺省开）。关了只停明细：只给原 ZoneRules.validate 的结论。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod280Config
extends RefCounted

const KEY := "zone.gate_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod280Config:
	var c := Mod280Config.new()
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
