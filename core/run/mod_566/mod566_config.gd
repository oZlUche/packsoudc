## MOD-566 开关：map.closing_exit_detail（倒计时撤离标记与实际可用出口对照，缺省开）。关了只停明细：倒计时、关门与撤离照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod566Config
extends RefCounted

const KEY := "map.closing_exit_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod566Config:
	var c := Mod566Config.new()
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
