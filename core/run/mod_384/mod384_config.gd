## MOD-384 开关：canteen.meal_sampling_detail（整锅抽样逐步还原与尺寸对照明细，缺省开）。关了只停明细：原 CanteenAudit 照算。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod384Config
extends RefCounted

const KEY := "canteen.meal_sampling_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod384Config:
	var c := Mod384Config.new()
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
