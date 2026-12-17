## MOD-43：四键的有效值。预查、鉴定按 Mod22AppraiserKeys.resolve（坏值只停本项、开发覆盖只收紧），盾与直伤按 Mod40Config。
## 原始配置原样保存，读回再解析一次；MOD-22 不在时预查、鉴定为关，原因 [constant Mod43Keys.WHY_ABSENT]。
class_name Mod43Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var gear: Mod40Config
var res22: Dictionary = {}
var have22 := false


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod43Config:
	var c := Mod43Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.gear = Mod40Config.from(c.raw)
	var K: Variant = Mod43Keys.m22_keys()
	c.have22 = K != null
	if c.have22:
		c.res22 = K.resolve(c.raw, c.dev)
	return c


static func without(off: Array) -> Mod43Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: String) -> bool:
	if key == Mod43Keys.SHIELD or key == Mod43Keys.HIT:
		return gear.on(StringName(key))
	if not have22:
		return false
	var K: Variant = Mod43Keys.m22_keys()
	return bool(K.on(res22, key))


func why(key: String) -> String:
	if key == Mod43Keys.SHIELD or key == Mod43Keys.HIT:
		return gear.why_off(StringName(key))
	if not have22:
		return Mod43Keys.WHY_ABSENT
	var K: Variant = Mod43Keys.m22_keys()
	return String(K.why(res22, key))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for k in Mod43Keys.ORDER:
		if not on(k):
			out.append(k)
	return out


func to_dict() -> Dictionary:
	return {"version": Mod43Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod43Config:
	return from(d.get("raw", {}), d.get("dev", {}))
