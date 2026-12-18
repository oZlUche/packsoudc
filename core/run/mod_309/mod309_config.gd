## MOD-309 开关：event.followup_detail（连续事件分支选择与待选明细，缺省开）。关了只停明细与核对：照原 NodeEvents.choose 直走，接哪一个事件一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod309Config
extends RefCounted

const KEY := "event.followup_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod309Config:
	var c := Mod309Config.new()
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
