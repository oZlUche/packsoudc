## MOD-358 开关：calibration.slice_visibility（试玩清单的逐 id 首处来源、到过 / 没到的点、静态与沿途分列的明细，缺省开）。关了只停明细：原 SliceAudit 照核。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod358Config
extends RefCounted

const KEY := "calibration.slice_visibility"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod358Config:
	var c := Mod358Config.new()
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
