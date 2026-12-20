## MOD-636 开关：battle.terminal_refuse（局结束后拒绝残留待战的开战请求，缺省开）。关了只停副本：原样照打。
## 写了非布尔：只停副本（invalid）。未知键原样留。
class_name Mod636Config
extends RefCounted

const KEY := "battle.terminal_refuse"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod636Config:
	var c := Mod636Config.new()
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
