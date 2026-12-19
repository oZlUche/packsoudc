## MOD-365 开关：calibration.manifest_check（实验清单与记录行回读对照的明细，缺省开）。关了只停明细：原 ExperimentManifest.make / stamp 照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod365Config
extends RefCounted

const KEY := "calibration.manifest_check"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod365Config:
	var c := Mod365Config.new()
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
