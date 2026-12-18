## MOD-334 开关：items.tag_display_detail（物品标签父类推导、隐藏项与各类别代表的明细与核对，缺省开）。关了只停明细：悬浮窗、一键出售照原 TagRegistry 走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod334Config
extends RefCounted

const KEY := "items.tag_display_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod334Config:
	var c := Mod334Config.new()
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
