## MOD-291 开关：faith.deed_detail（行为经验的逐条原值、实际进账与历史对账明细，缺省开）。关了只停明细与核对：照原 FaithPower.credit 直走，经验一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod291Config
extends RefCounted

const KEY := "faith.deed_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod291Config:
	var c := Mod291Config.new()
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
