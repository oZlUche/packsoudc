## MOD-372 开关：battle.diag_pin_detail（诊断包与观看记录写入、固定、清理逐步明细，缺省开）。关了只停明细：原 BattleDiagnostics 照写照清。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod372Config
extends RefCounted

const KEY := "battle.diag_pin_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod372Config:
	var c := Mod372Config.new()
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
