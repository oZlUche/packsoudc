## MOD-247 开关：death.detail（归零、坚持期与倒下的只读明细，缺省开）。关了只停明细：战斗、胜负、倒下时点照原样（明细本来就只读日志）。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod247Config
extends RefCounted

const KEY := "death.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod247Config:
	var c := Mod247Config.new()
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
