## MOD-239 开关：prime.detail（下一击加成的来源查询，缺省开）。关了只停查询：不挂旁听，战斗事件与战果照原样。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod239Config
extends RefCounted

const KEY := "prime.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod239Config:
	var c := Mod239Config.new()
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
