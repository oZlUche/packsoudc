## MOD-44：三键的有效值。趁乱按 Mod26ChaosKeys.resolve（坏值只停本项、开发覆盖只收紧），谈判、讨价按 Mod37Config。
## 原始配置原样保存，读回再解析；MOD-26 不在时趁乱为关，原因 [constant Mod44Keys.WHY_ABSENT]。
class_name Mod44Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var tray: Mod37Config
var res26: Dictionary = {}
var have26 := false


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod44Config:
	var c := Mod44Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.tray = Mod37Config.from(c.raw)
	var K: Variant = Mod44Keys.m26_keys()
	c.have26 = K != null
	if c.have26:
		c.res26 = K.resolve(c.raw, c.dev)
	return c


static func without(off: Array) -> Mod44Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: String) -> bool:
	if key != Mod44Keys.CHAOS:
		return tray.on(StringName(key))
	if not have26:
		return false
	var K: Variant = Mod44Keys.m26_keys()
	return bool(K.on(res26))


func why(key: String) -> String:
	if key != Mod44Keys.CHAOS:
		return tray.why_off(StringName(key))
	if not have26:
		return Mod44Keys.WHY_ABSENT
	var K: Variant = Mod44Keys.m26_keys()
	return String(K.why(res26))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for k in Mod44Keys.ORDER:
		if not on(k):
			out.append(k)
	return out


func to_dict() -> Dictionary:
	return {"version": Mod44Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod44Config:
	return from(d.get("raw", {}), d.get("dev", {}))
