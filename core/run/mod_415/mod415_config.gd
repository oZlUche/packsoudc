## MOD-415 开关：content.import_diag_detail（多份导入诊断的来源、路径、严重度与定位对照，缺省开）。关了只停明细：原导入照跑。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod415Config
extends RefCounted

const KEY := "content.import_diag_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod415Config:
	var c := Mod415Config.new()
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
