## MOD-482 开关：sets.progress_notice_detail（换盘时套装进度与刷新通知的逐步对照，缺省开）。关了只停明细：原追踪照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod482Config
extends RefCounted

const KEY := "sets.progress_notice_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod482Config:
	var c := Mod482Config.new()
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
