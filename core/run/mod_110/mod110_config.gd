## MOD-110 开关：不另设键，买东西只认 MOD-05 的 camp.market（默认开）；camp.* 原样交 MOD-05 快照（字段 [member s05]）。
## camp.market 写了非布尔：MOD-05 快照按没配置记 bad_value，本层只停购买（invalid）。付费换货键 camp.barter 与购买无关。
class_name Mod110Config
extends RefCounted

const K05 := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const KEY := "camp.market"
const VERSION := 1
const M05 := "res://core/meta/mod_05/mod05_camp_host.gd"

var raw: Dictionary = {}
var unknown: Dictionary = {}
var s05: Dictionary = {}
var here := true


static func present() -> bool:
	return ResourceLoader.exists(M05)


static func from(cfg: Variant, have: Variant = null, legacy: Variant = {}) -> Mod110Config:
	var c := Mod110Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.here = present() if have == null else bool(have)
	var k05: Array[String] = []
	for row in K05.KEYS:
		k05.append(String(row["key"]))
	k05.append(K05.TECH_EFFECTS_OFF)
	var rest := {}
	for k in c.raw:
		if k05.has(String(k)):
			rest[String(k)] = c.raw[k]
		else:
			c.unknown[String(k)] = c.raw[k]
	c.s05 = K05.snapshot(rest, legacy)
	return c


func bad() -> bool:
	return raw.has(KEY) and not (raw[KEY] is bool)


func on() -> bool:
	return here and not bad() and K05.on(s05, KEY)


func why_off() -> String:
	if not here:
		return "absent"
	if bad():
		return "invalid"
	return "" if on() else K05.why(s05, KEY)


func to_dict() -> Dictionary:
	var keys := {}
	for k in raw:
		keys[String(k)] = raw[k]
	return {"version": VERSION, "keys": keys}


static func from_dict(d: Dictionary, legacy: Variant = {}) -> Mod110Config:
	return from(d.get("keys", {}) if d.get("keys") is Dictionary else {}, null, legacy)
