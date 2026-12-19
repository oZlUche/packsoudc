## MOD-476 开关：affix.room_fit_detail（留白词条候选与背包真实容纳对照，缺省开）。关了只停明细：原词条生成照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod476Config
extends RefCounted

const KEY := "affix.room_fit_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod476Config:
	var c := Mod476Config.new()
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
