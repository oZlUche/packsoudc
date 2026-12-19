## MOD-397 开关：content.snapshot_changes_detail（内容快照旧表对现表的逐件分类与别名落点，缺省开）。关了只停明细：原 ContentSnapshot.problems 照查。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod397Config
extends RefCounted

const KEY := "content.snapshot_changes_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod397Config:
	var c := Mod397Config.new()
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
