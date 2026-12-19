## MOD-606 开关：faith.near_detail（亲近自然的首次到访加成、累计与下一战消耗明细，缺省开）。关了只停明细：原加成照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod606Config
extends RefCounted

const KEY := "faith.near_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod606Config:
	var c := Mod606Config.new()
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
