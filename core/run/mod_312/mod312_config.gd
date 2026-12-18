## MOD-312 开关：event.retype_detail（事件改点与直接改造的明细与核对，缺省开）。关了只停明细与核对：照原 NodeEvents.choose / retype 直走，改出来的一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod312Config
extends RefCounted

const KEY := "event.retype_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod312Config:
	var c := Mod312Config.new()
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
