## MOD-634 开关：shop.map_key_guard（商店开着时拦下漏到底下地图的按键，缺省开）。关了只停副本：原样漏下去。
## 写了非布尔：只停副本（invalid）。未知键原样留。
class_name Mod634Config
extends RefCounted

const KEY := "shop.map_key_guard"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod634Config:
	var c := Mod634Config.new()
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
