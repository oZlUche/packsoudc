## MOD-216 开关：只有批量入口 items.lock_same（缺省开）。关了只停「锁定同类 / 解锁同类」，单件锁定照常；关入口不解除已有的锁。
## 写了非布尔：只停批量（invalid）。未知键原样留。
class_name Mod216Config
extends RefCounted

const KEY := "items.lock_same"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod216Config:
	var c := Mod216Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


## 批量入口："" = 开；"off" / "invalid" = 停
func batch_why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return {"v": VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod216Config:
	return from(d.get("raw", {}))
