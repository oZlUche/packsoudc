## MOD-647 开关：food.bag_factor_check（吃下时记的包倍率与食物翻倍分开核，缺省开）。关了只停核对：吃、挪、编译照原样。
## 写了非布尔：只停核对（invalid）。未知键原样留。
class_name Mod647Config
extends RefCounted

const KEY := "food.bag_factor_check"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod647Config:
	var c := Mod647Config.new()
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
