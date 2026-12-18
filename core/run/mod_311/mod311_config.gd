## MOD-311 开关：event.loss_detail（事件交物的预告与实际失去明细，缺省开）。关了只停明细与核对：照原 NodeEvents.choose 直走，拿走的一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod311Config
extends RefCounted

const KEY := "event.loss_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod311Config:
	var c := Mod311Config.new()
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
