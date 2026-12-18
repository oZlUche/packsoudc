## MOD-303 开关：loot.bag_detail（战利品装袋缺口与逐抽明细，缺省开）。关了只停明细：给原 bags_for 的结果，不动掉落与随机数。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod303Config
extends RefCounted

const KEY := "loot.bag_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod303Config:
	var c := Mod303Config.new()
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
