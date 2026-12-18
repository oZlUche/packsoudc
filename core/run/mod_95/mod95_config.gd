## MOD-95 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；MOD-09 不在 = absent；未知键原样留。
## MOD-09 七项（progress.* / assist.*）原样交 [Mod09Config]（字段 [member c09]）。
class_name Mod95Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var c09: Mod09Config = null


static func from(cfg: Variant, have: Variant = null) -> Mod95Config:
	var c := Mod95Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod95Keys.present() if have == null else bool(have)
	var rest := {}
	for k in c.raw:
		var sk := StringName(String(k))
		if Mod95Keys.has(sk):
			continue
		if Mod09Keys.ORDER.has(sk):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.c09 = Mod09Config.from(rest)
	for key in Mod95Keys.ORDER:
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
	if Mod09Keys.ORDER.has(key):
		return c09.on(key)
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	return String(reasons.get(key, "absent"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod09Keys.ORDER:
		if not c09.on(key):
			out.append(String(key))
	for key in Mod95Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod95Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary) -> Mod95Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {})
