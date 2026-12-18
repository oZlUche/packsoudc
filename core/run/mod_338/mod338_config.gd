## MOD-338 开关：hunter.flee_detail（猎手普通逃跑的显示概率、实际概率、掷骰与冷却的明细与核对，缺省开）。关了只停明细：原遭遇屏与 flee 照走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod338Config
extends RefCounted

const KEY := "hunter.flee_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod338Config:
	var c := Mod338Config.new()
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
