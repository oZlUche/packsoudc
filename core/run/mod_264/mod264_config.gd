## MOD-264 开关：chest.hold_hint（宝箱长按的进度提示，缺省开）。关了只停提示文字：照样要按满、照样只开一次。
## 写了非布尔：只停提示（invalid）。未知键原样留。
class_name Mod264Config
extends RefCounted

const KEY := "chest.hold_hint"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod264Config:
	var c := Mod264Config.new()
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
