## MOD-390 开关：npc.chatter_detail（通用闲话可选集合与近期去重的逐步明细，缺省开）。关了只停明细：原 NpcChatter.next_line 照掷。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod390Config
extends RefCounted

const KEY := "npc.chatter_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod390Config:
	var c := Mod390Config.new()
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
