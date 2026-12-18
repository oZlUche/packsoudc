## MOD-260 开关：ground.layout_hint（地面落点的预览与读回提示，缺省开）。关了只停布局提示：放下、拾取、落点照原样，不限制。
## 写了非布尔：只停提示（invalid）。未知键原样留。
class_name Mod260Config
extends RefCounted

const KEY := "ground.layout_hint"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod260Config:
	var c := Mod260Config.new()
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
