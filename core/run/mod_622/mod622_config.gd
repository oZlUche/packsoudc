## MOD-622 开关：shop.hint_scope（店内首访提示只撤这一条、回地图重排告示的隔离副本，缺省开）。关了只停本项：原店屏与告示层照常。
## 写了非布尔：只停本项（invalid）。未知键原样留。
class_name Mod622Config
extends RefCounted

const KEY := "shop.hint_scope"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod622Config:
	var c := Mod622Config.new()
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
