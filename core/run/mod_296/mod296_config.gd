## MOD-296 开关：pool.draw_detail（主题奖励池逐行权重、合计概率与逐次抽取明细，缺省开）。关了只停明细：给原 probabilities，不动随机数。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod296Config
extends RefCounted

const KEY := "pool.draw_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod296Config:
	var c := Mod296Config.new()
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
