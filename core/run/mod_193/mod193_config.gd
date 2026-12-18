## MOD-193 开关：只有一个可选提醒键 reward.pending_notice（默认开）。保全（待存清单再入库）不设开关，提醒关着照样入库。
## 写了非布尔：只停提醒（invalid），入库照常。未知键原样留。
class_name Mod193Config
extends RefCounted

const KEY := "reward.pending_notice"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod193Config:
	var c := Mod193Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


func bad() -> bool:
	return raw.has(KEY) and not (raw[KEY] is bool)


## 提醒开不开："" = 开；"off" / "invalid" = 不提醒（不影响入库）
func notice_why() -> String:
	if bad():
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return {"v": VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod193Config:
	return from(d.get("raw", {}))
