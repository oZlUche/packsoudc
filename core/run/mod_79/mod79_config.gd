## MOD-79 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；原演练不在 = absent；未知键原样留。
class_name Mod79Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant, have: Variant = null) -> Mod79Config:
	var c := Mod79Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod79Keys.present() if have == null else bool(have)
	for k in c.raw:
		if not Mod79Keys.has(StringName(String(k))):
			c.unknown[String(k)] = c.raw[k]
	for key in Mod79Keys.ORDER:
		var why := ""
		if not here:
			why = "absent"
		elif c.raw.has(String(key)):
			var v: Variant = c.raw[String(key)]
			if not (v is bool):
				why = "invalid"
			elif not bool(v):
				why = "disabled"
		c.reasons[key] = why
		c.effective[key] = why == ""
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	return String(reasons.get(key, "absent"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod79Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod79Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary) -> Mod79Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {})
