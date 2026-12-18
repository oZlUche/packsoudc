## MOD-94 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；原服务不在 = absent；未知键原样留。
## MOD-32 两键（loan.new / loan.restore）原样交 [Mod32Config]（字段 [member c32]）。
class_name Mod94Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var c32: Mod32Config = null


static func from(cfg: Variant, have: Variant = null) -> Mod94Config:
	var c := Mod94Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod94Keys.present() if have == null else bool(have)
	var rest := {}
	for k in c.raw:
		var sk := StringName(String(k))
		if Mod94Keys.has(sk):
			continue
		if Mod32Keys.has(sk):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.c32 = Mod32Config.from(rest)
	for key in Mod94Keys.ORDER:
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
	if Mod32Keys.has(key):
		return c32.on(key)
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	if Mod32Keys.has(key):
		return c32.why_off(key)
	return String(reasons.get(key, "absent"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod32Keys.ORDER:
		if not c32.on(key):
			out.append(String(key))
	for key in Mod94Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod94Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary) -> Mod94Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {})
