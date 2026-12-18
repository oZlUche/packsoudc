## MOD-243 开关：convert.detail（状态转化 / 复制的明细，缺省开）。关了只停明细：转化照原 ConvertStatus.apply 跑，层数与事件照原样。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod243Config
extends RefCounted

const KEY := "convert.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod243Config:
	var c := Mod243Config.new()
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
