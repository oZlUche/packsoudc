## MOD-556 开关：map.exit_budget_detail（共用撤离点的行动预算与到达时限对照，缺省开）。关了只停明细：走路、倒计时与撤离照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod556Config
extends RefCounted

const KEY := "map.exit_budget_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod556Config:
	var c := Mod556Config.new()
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
