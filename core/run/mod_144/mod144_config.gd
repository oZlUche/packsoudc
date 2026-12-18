## MOD-144：本卡一个独立键 [constant KEY]（负重效果：走图倍率 + 开场减益）。未写 = 开；非布尔 = invalid，只停这一项。
class_name Mod144Config
extends RefCounted

const KEY := &"load.effects"

var raw: Variant = null
var enabled := true
var reason := ""


static func from(src: Variant) -> Mod144Config:
	var c := Mod144Config.new()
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
