## MOD-07：一趟冻结的新增独立键（[Mod07Keys.ORDER]）。开局与正式续玩按共享设置，回放按存档快照。
## 写了非布尔值 = invalid：不启用新候选，回到默认（开）；未写 = 默认开。
class_name Mod07Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}


static func from(src: Variant) -> Mod07Config:
	var c := Mod07Config.new()
	var d: Dictionary = src if src is Dictionary else {}
	for key in Mod07Keys.ORDER:
		var want := true
		var why := ""
		if d.has(String(key)):
			var v: Variant = d[String(key)]
			c.raw[String(key)] = v
			if v is bool:
				want = v
				why = "" if want else "disabled"
			else:
				why = "invalid"
		c.effective[String(key)] = want
		c.reasons[String(key)] = why
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(String(key), true))


func query(key: StringName) -> Dictionary:
	if not Mod07Keys.has(key):
		return {"key": String(key), "known": false, "enabled": false, "reason": "unknown"}
	return {"key": String(key), "known": true, "enabled": on(key), "reason": String(reasons.get(String(key), ""))}


func to_dict() -> Dictionary:
	return raw.duplicate(true)
