## MOD-169：返营入库的本层开关。只有一项：食堂分流（食材先进食材仓）。缺省开；非布尔值 = 只停这一项并标原因。
class_name Mod169Config
extends RefCounted

const SPLIT := "store.canteen_split"
const WHY_INVALID := "invalid"

var split: bool = true
var invalid: Array = []


static func parse(raw: Variant) -> Mod169Config:
	var c := Mod169Config.new()
	var d: Dictionary = raw if raw is Dictionary else {}
	if d.has(SPLIT):
		if d[SPLIT] is bool:
			c.split = bool(d[SPLIT])
		else:
			c.split = false
			c.invalid.append(SPLIT)
	return c


func to_dict() -> Dictionary:
	return {"split": split, "invalid": invalid.duplicate()}
