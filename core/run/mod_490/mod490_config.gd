## MOD-490 开关：loot.treasure_pick_detail（珍宝两层抽选逐次重放对照，缺省开）。关了只停明细：原掉落照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod490Config
extends RefCounted

const KEY := "loot.treasure_pick_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod490Config:
	var c := Mod490Config.new()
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
