## MOD-209 开关：只有可选领取提示 bag.grant_notice（缺省开）。发放本身不设开关，提示关着照样一次性授予。
## 写了非布尔：只停提示（invalid）。未知键原样留。
class_name Mod209Config
extends RefCounted

const KEY := "bag.grant_notice"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod209Config:
	var c := Mod209Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


## 提示开不开："" = 开；"off" / "invalid" = 不提示（不影响授予）
func notice_why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return {"v": VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod209Config:
	return from(d.get("raw", {}))
