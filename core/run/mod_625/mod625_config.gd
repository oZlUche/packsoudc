## MOD-625 开关：search.win_resume_trace（搜索遭遇打赢后接着搜的追踪明细，缺省开）。关了只停明细：原搜索、遭遇、逃跑、开战照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod625Config
extends RefCounted

const KEY := "search.win_resume_trace"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod625Config:
	var c := Mod625Config.new()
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
