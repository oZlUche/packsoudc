## MOD-417 开关：content.part_refs_detail（规则构件引用的还原、复制隔离与写回对照，缺省开）。关了只停明细：原库与导出照常。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod417Config
extends RefCounted

const KEY := "content.part_refs_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod417Config:
	var c := Mod417Config.new()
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
