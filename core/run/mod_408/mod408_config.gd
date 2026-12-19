## MOD-408 开关：items.volume_detail（物品逐朝向实占格、体积档与双语称呼对照，缺省开）。关了只停明细：原 ItemVolume 照算。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod408Config
extends RefCounted

const KEY := "items.volume_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod408Config:
	var c := Mod408Config.new()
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
