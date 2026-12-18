## MOD-351 开关：battle.viewing_clock（观看计时的独立重算、与原记录的对照、读回核对的明细，缺省开）。关了只停明细：原 ViewingSession 照记。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod351Config
extends RefCounted

const KEY := "battle.viewing_clock"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod351Config:
	var c := Mod351Config.new()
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
