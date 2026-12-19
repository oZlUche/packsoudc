## MOD-550 开关：map.road_limit_detail（环图手改道路长度与布局校验对照，缺省开）。关了只停明细：生成与校验照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod550Config
extends RefCounted

const KEY := "map.road_limit_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod550Config:
	var c := Mod550Config.new()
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
