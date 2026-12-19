## MOD-580 开关：map.follow_detail（走图中镜头跟随、空格锁定与手动接管的逐帧明细，缺省开）。关了只停明细：镜头照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod580Config
extends RefCounted

const KEY := "map.follow_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod580Config:
	var c := Mod580Config.new()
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
