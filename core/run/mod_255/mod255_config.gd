## MOD-255 开关：echo.detail（元素回响的触发窗口与补层明细，缺省开）。关了只停明细：回响照原 EchoStatus 规则跑，层数照原样。
## 写了非布尔：只停查询（invalid）。未知键原样留。
class_name Mod255Config
extends RefCounted

const KEY := "echo.detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod255Config:
	var c := Mod255Config.new()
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
