## MOD-421 开关：content.asset_parity_detail（作者配置与运行资产的逐项差异明细，缺省开）。关了只停明细：原一致性检查照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod421Config
extends RefCounted

const KEY := "content.asset_parity_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod421Config:
	var c := Mod421Config.new()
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
