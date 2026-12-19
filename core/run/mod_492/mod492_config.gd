## MOD-492 开关：loot.bounty_pool_detail（节点额外奖励有效池与抽取序列对照，缺省开）。关了只停明细：原额外奖励照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod492Config
extends RefCounted

const KEY := "loot.bounty_pool_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod492Config:
	var c := Mod492Config.new()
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
