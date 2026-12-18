## MOD-102 开关：camp.* 原样交 MOD-05 快照（字段 [member s05]）——没写 = 开；false = 关；未知键原样留。
## camp.alchemy 写了非布尔：MOD-05 快照按没配置记 bad_value，本层照验收规矩只停炼金（invalid）。
## MOD-05 不在 = absent（预览、确认都拒）。
class_name Mod102Config
extends RefCounted

const K05 := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

var raw: Dictionary = {}
var unknown: Dictionary = {}
var s05: Dictionary = {}
var here := true


static func _k05() -> Array[String]:
	var out: Array[String] = []
	for row in K05.KEYS:
		out.append(String(row["key"]))
	out.append(K05.TECH_EFFECTS_OFF)
	return out


static func from(cfg: Variant, have: Variant = null, legacy: Variant = {}) -> Mod102Config:
	var c := Mod102Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.here = Mod102Keys.present() if have == null else bool(have)
	var rest := {}
	var k05 := _k05()
	for k in c.raw:
		if k05.has(String(k)):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.s05 = K05.snapshot(rest, legacy)
	return c


func bad() -> bool:
	return raw.has(Mod102Keys.ALCHEMY) and not (raw[Mod102Keys.ALCHEMY] is bool)


func on() -> bool:
	return here and not bad() and K05.on(s05, Mod102Keys.ALCHEMY)


func why_off() -> String:
	if not here:
		return "absent"
	if bad():
		return "invalid"
	return "" if on() else K05.why(s05, Mod102Keys.ALCHEMY)


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": Mod102Keys.VERSION, "keys": keys}


static func from_dict(d: Dictionary, legacy: Variant = {}) -> Mod102Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {}, null, legacy)
