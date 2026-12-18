## MOD-99 开关：没写 = 开；false = 关（disabled）；非布尔 = 只停本项（invalid）；MOD-05 不在 = absent；未知键原样留。
## MOD-05 的 camp.* 键原样交 MOD-05 快照（字段 [member s05]，坏值、旧键、依赖按 MOD-05 原规则）。
class_name Mod99Config
extends RefCounted

const K05 := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var unknown: Dictionary = {}
var s05: Dictionary = {}


static func _k05() -> Array[String]:
	var out: Array[String] = []
	for row in K05.KEYS:
		out.append(String(row["key"]))
	out.append(K05.TECH_EFFECTS_OFF)
	return out


static func from(cfg: Variant, have: Variant = null, legacy: Variant = {}) -> Mod99Config:
	var c := Mod99Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	var here := Mod99Keys.present() if have == null else bool(have)
	var rest := {}
	var k05 := _k05()
	for k in c.raw:
		if Mod99Keys.has(StringName(String(k))):
			continue
		if k05.has(String(k)):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.s05 = K05.snapshot(rest, legacy)
	for key in Mod99Keys.ORDER:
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
	for key in Mod99Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod99Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary, legacy: Variant = {}) -> Mod99Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {}, null, legacy)
