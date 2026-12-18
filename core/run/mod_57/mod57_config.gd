## MOD-57：一份原始表并排解析成 MOD-50 配置（偷取三键 + 供选八键）与 MOD-30 配置（选单四键，按路径取；不在 = null）。
class_name Mod57Config
extends RefCounted

var raw: Dictionary = {}
var c50: Mod50Config
var c30: Variant = null


static func from(cfg: Variant) -> Mod57Config:
	var c := Mod57Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.c50 = Mod50Config.from(c.raw)
	var M: Variant = Mod57Keys.get_script_at(Mod57Keys.M30_CONFIG)
	if M != null and Mod57Keys.has30():
		c.c30 = M.from(c.raw)
	return c


static func without(off: Array) -> Mod57Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


## 偷取在选单上关着的原因（"" = 开）。MOD-30 不在时按原始值读：缺 = 开，false = disabled，非布尔 = invalid（只停本项）
func steal_off() -> String:
	if c30 != null:
		return String(c30.why_off("steal"))
	if not raw.has(Mod57Keys.STEAL_KEY):
		return ""
	var v: Variant = raw[Mod57Keys.STEAL_KEY]
	if v is bool:
		return "" if v else "disabled"
	return "invalid"


func off_keys() -> Array[String]:
	var out: Array[String] = c50.off_keys()
	if c30 != null:
		for k in c30.off_keys():
			if not out.has(String(k)):
				out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod57Keys.VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod57Config:
	return from(d.get("raw", {}))
