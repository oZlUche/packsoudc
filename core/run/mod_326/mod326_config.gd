## MOD-326 开关：event.item_condition_detail（事件道具条件逐件明细与禁用原因核对，缺省开）。关了只停明细与核对：照原 NodeEvents.choose 直走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod326Config
extends RefCounted

const KEY := "event.item_condition_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod326Config:
	var c := Mod326Config.new()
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
