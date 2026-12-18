## MOD-330 开关：board.contour_detail（缺格棋盘边框拼件的独立还原与对角接触核对，缺省开）。关了只停核对明细：原 BoardContour.pieces 照画，导入器照拦。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod330Config
extends RefCounted

const KEY := "board.contour_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod330Config:
	var c := Mod330Config.new()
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
