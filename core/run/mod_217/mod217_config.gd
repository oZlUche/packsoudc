## MOD-217 开关：局内换包 bag.replace（缺省开）。关了只停「用手上的包替换棋盘上的包」，平常摆东西、拿包放包照旧。
## 写了非布尔：只停换包（invalid）。未知键原样留。
class_name Mod217Config
extends RefCounted

const KEY := "bag.replace"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod217Config:
	var c := Mod217Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


## "" = 开；"off" / "invalid" = 停
func why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return raw.duplicate(true)


static func from_dict(d: Dictionary) -> Mod217Config:
	return from(d)
