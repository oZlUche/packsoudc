## MOD-225 开关：income.bonus（进账加成，缺省开）。关了只停加成：照原数进账，信号、余额与花钱照旧。
## 写了非布尔：只停加成（invalid）。未知键原样留。
class_name Mod225Config
extends RefCounted

const KEY := "income.bonus"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod225Config:
	var c := Mod225Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


## "" = 开；"off" / "invalid" = 停加成
func why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return raw.duplicate(true)
