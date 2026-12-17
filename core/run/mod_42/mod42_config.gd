## MOD-42：三键的有效值。眼力与预告按 Mod28TheftKeys.resolve（坏值只停本项、开发覆盖只收紧），踩点按 Mod39Config。
## 原始配置原样保存，读回再解析一次；MOD-28 不在时眼力与预告为关，原因 [constant Mod42Keys.WHY_ABSENT]。
class_name Mod42Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var case_cfg: Mod39Config
var res28: Dictionary = {}
var have28 := false


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod42Config:
	var c := Mod42Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.case_cfg = Mod39Config.from(c.raw)
	var K: Variant = Mod42Keys.m28_keys()
	c.have28 = K != null
	if c.have28:
		c.res28 = K.resolve(c.raw, c.dev)
	return c


## 只把 [param off] 里的键写成 false
static func without(off: Array) -> Mod42Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: String) -> bool:
	if key == Mod42Keys.CASE:
		return case_cfg.on(Mod39Keys.CASE)
	if not have28:
		return false
	var K: Variant = Mod42Keys.m28_keys()
	return bool(K.on(res28, key))


func why(key: String) -> String:
	if key == Mod42Keys.CASE:
		return case_cfg.why_off(Mod39Keys.CASE)
	if not have28:
		return Mod42Keys.WHY_ABSENT
	var K: Variant = Mod42Keys.m28_keys()
	return String(K.why(res28, key))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for k in Mod42Keys.ORDER:
		if not on(k):
			out.append(k)
	return out


func to_dict() -> Dictionary:
	return {"version": Mod42Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod42Config:
	return from(d.get("raw", {}), d.get("dev", {}))
