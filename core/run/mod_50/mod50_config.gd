## MOD-50：两份有效配置并排。偷取三键按 Mod42Config（坏值只停本项、开发覆盖只收紧），供选八键按 MOD-31 的配置
## （按路径取；不在 = null，本层只拒）。原始配置原样保存，读回再解析一次。
class_name Mod50Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var c42: Mod42Config
var c31: Variant = null


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod50Config:
	var c := Mod50Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.c42 = Mod42Config.from(c.raw, c.dev)
	var M: Variant = Mod50Keys.m31_config()
	if M != null:
		c.c31 = M.from(c.raw)
	return c


## 只把 [param off] 里的键写成 false
static func without(off: Array) -> Mod50Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func off_keys() -> Array[String]:
	var out: Array[String] = c42.off_keys()
	if c31 != null:
		for k in c31.off_keys():
			out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod50Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod50Config:
	return from(d.get("raw", {}), d.get("dev", {}))
