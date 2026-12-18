## MOD-265 开关：forge.enchant_check（铸牌附魔前的选牌与核对，缺省开）。关了只停这层核对：直接照原 InventoryService.enchant 走（原样，不加保护）。
## 写了非布尔：只停核对（invalid）。未知键原样留。
class_name Mod265Config
extends RefCounted

const KEY := "forge.enchant_check"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod265Config:
	var c := Mod265Config.new()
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
