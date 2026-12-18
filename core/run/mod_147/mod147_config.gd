## MOD-147：侦察的两项开关。intel.scout（侦察加成计入视野）、intel.display（辅助展示：预演出哪些点会被看清）。
## 没写 = 开；写了布尔照写的；非布尔 = 只停这一项（关，原因 invalid）。难度本身的视野规则不归开关。
class_name Mod147Config
extends RefCounted

const SCOUT := &"intel.scout"
const DISPLAY := &"intel.display"
const KEYS: Array[StringName] = [SCOUT, DISPLAY]

var on_map: Dictionary = {}
var reasons: Dictionary = {}


static func from(raw: Variant) -> Mod147Config:
	var c := Mod147Config.new()
	var src: Dictionary = raw if raw is Dictionary else {}
	for k in KEYS:
		var want := true
		var why := ""
		if src.has(String(k)):
			var v: Variant = src[String(k)]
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
