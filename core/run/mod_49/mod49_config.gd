## MOD-49：一份原始开关表（与可选开发覆盖）拆给两边：躲藏 / 轻步交 [Mod33DodgeKeys].resolve，假退 / 借势交 MOD-34 的
## resolve（按路径载入）。两边口径相同：缺键 = 开，真假照用，坏值只停本项，开发覆盖只能关。两边都不认的键原样留、不启用。
class_name Mod49Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var res33: Dictionary = {}
var res34: Dictionary = {}     # MOD-34 不在 = {}
var ready34 := false
var unknown: Dictionary = {}


static func from(cfg: Variant, dev_in: Variant = {}) -> Mod49Config:
	var c := Mod49Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_in as Dictionary).duplicate(true) if dev_in is Dictionary else {}
	var r33 := {}
	var r34 := {}
	for k in c.raw:
		var key := String(k)
		if Mod49Keys.of33(key):
			r33[key] = c.raw[k]
		elif Mod49Keys.of34(key):
			r34[key] = c.raw[k]
		else:
			c.unknown[key] = c.raw[k]
	c.res33 = Mod33DodgeKeys.resolve(r33, c.dev)
	var ks: Variant = Mod49Keys.m34(Mod49Keys.M34_KEYS)
	if ks != null:
		c.res34 = ks.resolve(r34, c.dev)
		c.ready34 = true
	return c


static func without(off: Array) -> Mod49Config:
	var r := {}
	for key in off:
		r[String(key)] = false
	return from(r)


func on(key: String) -> bool:
	if Mod49Keys.of33(key):
		return Mod33DodgeKeys.on(res33, key)
	if Mod49Keys.of34(key):
		return ready34 and bool(Mod49Keys.m34(Mod49Keys.M34_KEYS).on(res34, key))
	return false


func why(key: String) -> String:
	if Mod49Keys.of33(key):
		return Mod33DodgeKeys.why(res33, key)
	if Mod49Keys.of34(key):
		return "absent" if not ready34 else String(Mod49Keys.m34(Mod49Keys.M34_KEYS).why(res34, key))
	return "unknown"


## 四键有效值（按 [constant Mod49Keys.ORDER]）
func keys() -> Array:
	var out: Array = []
	for key in Mod49Keys.ORDER:
		out.append(on(key))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod49Keys.VERSION, "cfg": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod49Config:
	return from(d.get("cfg", {}), d.get("dev", {}))
