## MOD-279 开关：search.floor_detail（搜索保底的逐件解释，缺省开）。关了只停解释：仍只在副本上跑原 draw_items 给出结果，不推进真实会话。
## 写了非布尔：只停解释（invalid）。未知键原样留。
class_name Mod279Config
extends RefCounted

const KEY := "search.floor_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod279Config:
	var c := Mod279Config.new()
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
