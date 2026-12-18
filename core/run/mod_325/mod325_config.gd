## MOD-325 开关：hunter.move_detail（猎手行动选择的明细与核对，缺省开）。关了只停明细与核对：照原 step_to / _move 直走，猎手走的一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod325Config
extends RefCounted

const KEY := "hunter.move_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod325Config:
	var c := Mod325Config.new()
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
