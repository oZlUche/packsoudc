## MOD-273 开关：chest.place_check（布箱核对，缺省开）。关了只停核对与登记：照原 ChestPlacer.roll / roll_one 直走。
## 写了非布尔：只停核对（invalid）。未知键原样留。
class_name Mod273Config
extends RefCounted

const KEY := "chest.place_check"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod273Config:
	var c := Mod273Config.new()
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
