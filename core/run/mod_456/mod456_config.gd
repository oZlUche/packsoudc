## MOD-456 开关：combat.shared_rule_state_detail（共用规则定义时逐实例状态对照，缺省开）。关了只停明细：原战斗照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod456Config
extends RefCounted

const KEY := "combat.shared_rule_state_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod456Config:
	var c := Mod456Config.new()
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
