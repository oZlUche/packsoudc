## MOD-619 开关：faith.near_trace（亲近自然去向的逐场明细，缺省开）。关了只停明细：原牌、原战斗与结算照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod619Config
extends RefCounted

const KEY := "faith.near_trace"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod619Config:
	var c := Mod619Config.new()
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
