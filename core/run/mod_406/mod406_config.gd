## MOD-406 开关：faith.battle_deed_detail（战斗账里出手种类与战斗类型的独立重建，缺省开）。关了只停明细：原 battle_summary 与行为构件照算。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod406Config
extends RefCounted

const KEY := "faith.battle_deed_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod406Config:
	var c := Mod406Config.new()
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
