## MOD-336 开关：event.resource_order_detail（同一事件多笔收付、体力耗尽判定的逐笔明细与核对，缺省开）。关了只停明细：原 NodeEvents.choose 照走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod336Config
extends RefCounted

const KEY := "event.resource_order_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod336Config:
	var c := Mod336Config.new()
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
