## MOD-414 开关：text.number_lint_detail（说明文字数字检查的逐段归类、漏检误报与路径对照，缺省开）。关了只停明细：原 TextLint 照查。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod414Config
extends RefCounted

const KEY := "text.number_lint_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod414Config:
	var c := Mod414Config.new()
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
