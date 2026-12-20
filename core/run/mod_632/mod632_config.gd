## MOD-632 开关：camp.result_redraw（营地使用结果按消息键与当次参数重绘，缺省开）。关了只停副本：原营地照旧。
## 写了非布尔：只停副本（invalid）。未知键原样留。
class_name Mod632Config
extends RefCounted

const KEY := "camp.result_redraw"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod632Config:
	var c := Mod632Config.new()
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
