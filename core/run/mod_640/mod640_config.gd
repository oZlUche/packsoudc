## MOD-640 开关：tech.submit_target_check（科技上交按钮的有效目标核对与隔离副本，缺省开）。关了只停本项：原上交照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod640Config
extends RefCounted

const KEY := "tech.submit_target_check"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod640Config:
	var c := Mod640Config.new()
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
