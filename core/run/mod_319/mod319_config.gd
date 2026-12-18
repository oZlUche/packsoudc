## MOD-319 开关：event.gift_detail（事件赠物清单与地面实收的明细与核对，缺省开）。关了只停明细与核对：照原 NodeEvents.choose 直走，发的一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod319Config
extends RefCounted

const KEY := "event.gift_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod319Config:
	var c := Mod319Config.new()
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
