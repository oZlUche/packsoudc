## MOD-84 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；原演练不在 = absent；未知键原样留。
## 返程五键（return.judge / pocket / again / light / shield）原样交 [Mod19Config]（字段 [member c19]），MOD-69 照它走。
class_name Mod84Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var c19: Mod19Config = null


static func from(cfg: Variant, have: Variant = null) -> Mod84Config:
	var c := Mod84Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod84Keys.present() if have == null else bool(have)
	var rest := {}
	for k in c.raw:
		var sk := StringName(String(k))
		if Mod84Keys.has(sk):
			continue
		if Mod19Keys.has(sk):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.c19 = Mod19Config.from(rest)
	for key in Mod84Keys.ORDER:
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
	for key in Mod84Keys.ORDER:
		if not on(key):
			out.append(String(key))
	for key in Mod19Keys.ORDER:
		if not c19.on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod84Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary) -> Mod84Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {})
