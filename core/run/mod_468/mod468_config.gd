## MOD-468 开关：items.charge_art_detail（剩余耐久对应的图档与破损稀有度对照，缺省开）。关了只停明细：原显示照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod468Config
extends RefCounted

const KEY := "items.charge_art_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod468Config:
	var c := Mod468Config.new()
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
