## MOD-143：休息点三项开关。rest.restore（通用休息入口：回体力那几项）、rest.altar（神坛：献祭 / 特殊操作、祷告）、rest.forge（铸炉）。
## 没写 = 开；写了布尔照写的；写了非布尔 = 只停这一项（关，原因 invalid）。削箭、离开不归开关。
class_name Mod143Config
extends RefCounted

const REST := &"rest.restore"
const ALTAR := &"rest.altar"
const FORGE := &"rest.forge"
const KEYS: Array[StringName] = [REST, ALTAR, FORGE]

var on_map: Dictionary = {}
var reasons: Dictionary = {}
var raw: Dictionary = {}


static func from(p_raw: Variant) -> Mod143Config:
	var c := Mod143Config.new()
	c.raw = (p_raw as Dictionary).duplicate(true) if p_raw is Dictionary else {}
	for k in KEYS:
		var want := true
		var why := ""
		if c.raw.has(String(k)):
			var v: Variant = c.raw[String(k)]
			if v is bool:
				want = v
				why = "" if v else "disabled"
			else:
				want = false
				why = "invalid"
		c.on_map[k] = want
		c.reasons[k] = why
	return c


func on(key: StringName) -> bool:
	return bool(on_map.get(key, true))


func query() -> Dictionary:
	var out := {}
	for k in KEYS:
		out[String(k)] = [on_map[k], reasons[k]]
	return out
