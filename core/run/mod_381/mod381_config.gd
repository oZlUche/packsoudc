## MOD-381 开关：canteen.fit_detail（食材仓和锅扩容的逐件去向对照，缺省开）。关了只停明细：原 Canteen.fit 照扩（副本上）。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod381Config
extends RefCounted

const KEY := "canteen.fit_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod381Config:
	var c := Mod381Config.new()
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
