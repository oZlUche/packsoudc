## MOD-370 开关：battle.archive_read（残缺档案逐份判定、列不出原因与前后字节比对的明细，缺省开）。关了只停明细：原 BattleArchive 照列照读。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod370Config
extends RefCounted

const KEY := "battle.archive_read"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod370Config:
	var c := Mod370Config.new()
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
