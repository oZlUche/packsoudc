## MOD-643 开关：map.overlay_key_owner（顶层叠层开着时拦下漏到底下地图的 N / 1，缺省开）。关了只停副本：原样漏下去。
## 写了非布尔：只停副本（invalid）。未知键原样留。
class_name Mod643Config
extends RefCounted

const KEY := "map.overlay_key_owner"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod643Config:
	var c := Mod643Config.new()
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
