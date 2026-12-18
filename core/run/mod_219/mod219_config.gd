## MOD-219 开关：favorites.badge（收藏角标与丝带的显示）、favorites.edit（切收藏）。都缺省开。
## 关角标只不画，出售照样跳过收藏；关编辑只拦切换，已有收藏不抹。写了非布尔：只停那一项（invalid）。未知键原样留。
## 出售保护不设开关（不改售卖逻辑）。
class_name Mod219Config
extends RefCounted

const BADGE := "favorites.badge"
const EDIT := "favorites.edit"
const KEYS := [BADGE, EDIT]
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod219Config:
	var c := Mod219Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if not KEYS.has(String(k)):
			c.unknown[String(k)] = c.raw[k]
	return c


## "" = 开；"off" / "invalid" = 停
func why(key: String) -> String:
	if raw.has(key) and not (raw[key] is bool):
		return "invalid"
	if raw.has(key) and not bool(raw[key]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return raw.duplicate(true)


static func from_dict(d: Dictionary) -> Mod219Config:
	return from(d)
