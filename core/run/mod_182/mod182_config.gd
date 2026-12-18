## MOD-182 本层开关：两种局外增益来源各一项，外加提示一项。缺省都开；非布尔值只停这一项（同关）并标 invalid。
class_name Mod182Config
extends RefCounted

const SELECTED := "buffs.selected"     # 局外选用的（MetaState.active_buffs）
const TECH := "buffs.tech"             # 科技给的（MetaState.tech_buffs，派生结果只读）
const NOTICE := "buffs.notice"         # 同名、缺定义的提示（只管显示，不改生效值）
const KEYS: Array[String] = [SELECTED, TECH, NOTICE]

var values: Dictionary = {}
var invalid: Array[String] = []


static func from(raw: Variant) -> Mod182Config:
	var c := Mod182Config.new()
	var d: Dictionary = raw if raw is Dictionary else {}
	for k in KEYS:
		c.values[k] = true
		if d.has(k):
			if d[k] is bool:
				c.values[k] = d[k]
			else:
				c.values[k] = false
				c.invalid.append(k)
	return c


func on(k: String) -> bool:
	return bool(values.get(k, true))


func state_of(k: String) -> String:
	if invalid.has(k):
		return "invalid"
	return "on" if on(k) else "off"


func to_dict() -> Dictionary:
	var out := {}
	for k in KEYS:
		out[k] = state_of(k)
	return out
