## MOD-347 开关：battle.decisive_detail（决定性时段的独立枚举、与原结果的对照、回放实际观看范围的明细，缺省开）。关了只停明细：原 analyze 照走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod347Config
extends RefCounted

const KEY := "battle.decisive_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod347Config:
	var c := Mod347Config.new()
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
