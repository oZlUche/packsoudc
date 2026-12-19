## MOD-575 开关：map.link_profile_detail（环图候选连边的分项计数与计时，缺省开）。关了只停明细：生成照常，不采样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod575Config
extends RefCounted

const KEY := "map.link_profile_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod575Config:
	var c := Mod575Config.new()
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
