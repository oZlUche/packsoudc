## MOD-148：本卡一个独立键 [constant KEY]（读档安置的附属记录：本层回执与流水）。未写 = 开；非布尔 = invalid，只停这一项。
## 关了只停本层的附属记录；合法档照原 [method RunState.from_dict] 恢复，定价、存档格式、正式写盘都不动。
class_name Mod148Config
extends RefCounted

const KEY := &"save.rehome_log"

var raw: Variant = null
var enabled := true
var reason := ""


static func from(src: Variant) -> Mod148Config:
	var c := Mod148Config.new()
	var d: Dictionary = src if src is Dictionary else {}
	if d.has(String(KEY)):
		c.raw = d[String(KEY)]
		if c.raw is bool:
			c.enabled = c.raw
			c.reason = "" if c.enabled else "disabled"
		else:
			c.enabled = false
			c.reason = "invalid"
	return c


func to_dict() -> Dictionary:
	return {} if raw == null else {String(KEY): raw}
