## MOD-582 开关：map.danger_level_detail（混合危险区的显示等级、区形校验档位与节点实际危险的逐点对照明细，缺省开）。
## 关了只停明细：绘图、校验、危险档照常。写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod582Config
extends RefCounted

const KEY := "map.danger_level_detail"

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod582Config:
	var c := Mod582Config.new()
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
