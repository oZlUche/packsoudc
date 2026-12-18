## MOD-96 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；MOD-08 不在 = absent；未知键原样留。
## MOD-08 的 items.* 十项原样交 MOD-08 的快照（字段 [member s08]，坏值、旧档模块开关按 MOD-08 原规则）。
class_name Mod96Config
extends RefCounted

const K08 := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var s08: Dictionary = {}


## [param legacy]：交 MOD-08 快照的旧档 {"modules", "build_sample"}
static func from(cfg: Variant, have: Variant = null, legacy: Variant = {}) -> Mod96Config:
	var c := Mod96Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod96Keys.present() if have == null else bool(have)
	var rest := {}
	var k08 := K08.keys()
	for k in c.raw:
		if Mod96Keys.has(StringName(String(k))):
			continue
		if k08.has(String(k)):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.s08 = K08.snapshot(rest, legacy)
	for key in Mod96Keys.ORDER:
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
	if K08.keys().has(String(key)):
		return K08.on(s08, String(key))
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	if K08.keys().has(String(key)):
		return K08.why(s08, String(key))
	return String(reasons.get(key, "absent"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in K08.keys():
		if not K08.on(s08, key):
			out.append(key)
	for key in Mod96Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod96Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary, legacy: Variant = {}) -> Mod96Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {}, null, legacy)
