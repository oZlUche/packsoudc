## MOD-646 开关：map.neighbour_reach（首步邻点全被顶栏挡住时由副本对照调整视野，缺省开）。关了只停副本：原样不动。
## 写了非布尔：只停副本（invalid）。未知键原样留。
class_name Mod646Config
extends RefCounted

const KEY := "map.neighbour_reach"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod646Config:
	var c := Mod646Config.new()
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
