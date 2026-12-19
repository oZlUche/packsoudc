## MOD-374 开关：canteen.roast_detail（食材仓批量烤制逐件去向与对照明细，缺省开）。关了只停明细：原 Roast.roast_pantry 照烤。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod374Config
extends RefCounted

const KEY := "canteen.roast_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod374Config:
	var c := Mod374Config.new()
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
