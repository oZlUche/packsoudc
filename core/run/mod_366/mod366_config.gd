## MOD-366 开关：calibration.mutation_copy（难度实验改数的手算、换序与副本隔离对照明细，缺省开）。关了只停明细：原 BalanceMutation 照改。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod366Config
extends RefCounted

const KEY := "calibration.mutation_copy"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod366Config:
	var c := Mod366Config.new()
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
