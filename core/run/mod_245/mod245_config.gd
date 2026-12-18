## MOD-245 开关：wand.detail（法杖轮读的按杖明细，缺省开）。关了只停明细：不挂旁听，战斗事件与战果照原样。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod245Config
extends RefCounted

const KEY := "wand.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod245Config:
	var c := Mod245Config.new()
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
