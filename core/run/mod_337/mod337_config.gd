## MOD-337 开关：bag.local_cells_detail（转包时内容物本地坐标的逐格还原与核对，缺省开）。关了只停明细：原 detach_bag / attach_bag_shedding 照走。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod337Config
extends RefCounted

const KEY := "bag.local_cells_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod337Config:
	var c := Mod337Config.new()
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
