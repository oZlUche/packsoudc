## MOD-140 的开关快照（[Mod140Keys]）：未写 = 开；写了布尔照写；非布尔 = invalid，只停这一项。
class_name Mod140Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}


static func from(src: Variant) -> Mod140Config:
	var c := Mod140Config.new()
	var d: Dictionary = src if src is Dictionary else {}
	for key in Mod140Keys.ORDER:
		var want := true
		var why := ""
		if d.has(String(key)):
			var v: Variant = d[String(key)]
			c.raw[String(key)] = v
			if v is bool:
				want = v
				why = "" if want else "disabled"
			else:
				want = false
				why = "invalid"
		c.effective[String(key)] = want
		c.reasons[String(key)] = why
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(String(key), true))


func reason(key: StringName) -> String:
	return String(reasons.get(String(key), ""))


func to_dict() -> Dictionary:
	return raw.duplicate(true)
