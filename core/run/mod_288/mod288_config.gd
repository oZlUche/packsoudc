## MOD-288 开关：events.quota_detail（成组事件布点与全图限额明细，缺省开）。关了只停明细与核对：照原 EventPlacer 直走，布点一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod288Config
extends RefCounted

const KEY := "events.quota_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod288Config:
	var c := Mod288Config.new()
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
