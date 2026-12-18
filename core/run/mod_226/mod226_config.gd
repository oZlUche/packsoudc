## MOD-226 开关：clock.reason_detail（原因明细，缺省开）。关了只停原因：时间照走，消费者照收同次 total / delta，原因空着。
## 写了非布尔：只停原因明细（invalid）。未知键原样留。
class_name Mod226Config
extends RefCounted

const KEY := "clock.reason_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod226Config:
	var c := Mod226Config.new()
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
