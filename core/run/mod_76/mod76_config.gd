## MOD-76 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；原演练不在 = absent；未知键原样留。
## MOD-36 两键（soup.new / seed.new）原样交 [Mod36Config]（字段 [member c36]）。
class_name Mod76Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var c36: Mod36Config = null


static func from(cfg: Variant, have: Variant = null) -> Mod76Config:
	var c := Mod76Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod76Keys.present() if have == null else bool(have)
	var rest := {}
	for k in c.raw:
		var sk := StringName(String(k))
		if Mod76Keys.has(sk):
			continue
		if Mod36Keys.has(sk):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.c36 = Mod36Config.from(rest)
	for key in Mod76Keys.ORDER:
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
	for key in Mod76Keys.ORDER:
		if not on(key):
			out.append(String(key))
	for key in Mod36Keys.ORDER:
		if not c36.on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod76Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary) -> Mod76Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {})
