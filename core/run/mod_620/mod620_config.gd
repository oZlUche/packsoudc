## MOD-620 开关：camp.cost_sync（营地汇总与悬停的实扣对照，缺省开）。关了只停本项：原营地汇总、悬停与点击照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod620Config
extends RefCounted

const KEY := "camp.cost_sync"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod620Config:
	var c := Mod620Config.new()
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
