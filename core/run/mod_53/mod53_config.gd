## MOD-53：一份原始表并排解析成 MOD-41 配置（乘机效果）与 MOD-31 配置（供选八键，按路径取；不在 = null，本层只拒）。
class_name Mod53Config
extends RefCounted

var raw: Dictionary = {}
var c41: Mod41Config
var c31: Variant = null


static func from(cfg: Variant) -> Mod53Config:
	var c := Mod53Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.c41 = Mod41Config.from(c.raw)
	var M: Variant = Mod53Keys.get_script_at(Mod53Keys.M31_CONFIG)
	if M != null:
		c.c31 = M.from(c.raw)
	return c


static func without(off: Array) -> Mod53Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func off_keys() -> Array[String]:
	var out: Array[String] = c41.off_keys()
	if c31 != null:
		for k in c31.off_keys():
			out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod53Keys.VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod53Config:
	return from(d.get("raw", {}))
