## MOD-210 开关：只有可选明细 board.discard_detail（缺省开，回执里逐 UID 列回包架与放弃清单）。收包规则不设开关，明细关着照样收包。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod210Config
extends RefCounted

const KEY := "board.discard_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod210Config:
	var c := Mod210Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


func detail_why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return {"v": VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod210Config:
	return from(d.get("raw", {}))
