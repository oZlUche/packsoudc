## MOD-51：一份原始表并排解析成 MOD-41 配置（乘机）与 MOD-30 配置（选单四键，按路径取；不在 = null，本层只拒）。
class_name Mod51Config
extends RefCounted

var raw: Dictionary = {}
var c41: Mod41Config
var c30: Variant = null


static func from(cfg: Variant) -> Mod51Config:
	var c := Mod51Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.c41 = Mod41Config.from(c.raw)
	var M: Variant = Mod51Keys.get_script_at(Mod51Keys.M30_CONFIG)
	if M != null:
		c.c30 = M.from(c.raw)
	return c


static func without(off: Array) -> Mod51Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func off_keys() -> Array[String]:
	var out: Array[String] = c41.off_keys()
	if c30 != null:
		for k in c30.off_keys():
			out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod51Keys.VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod51Config:
	return from(d.get("raw", {}))
