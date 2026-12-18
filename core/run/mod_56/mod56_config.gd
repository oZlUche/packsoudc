## MOD-56：一份原始表并排解析成 MOD-51 配置（action.ambush + combat.wait_hit）与 MOD-53 配置（card.seize + combat.wait_hit，
## 按路径取；不在 = null）。三个开关互不牵连：关偷袭只挡选单，关乘机供选只挡新牌，关乘机效果只把份数换成 0。
class_name Mod56Config
extends RefCounted

var raw: Dictionary = {}
var c51: Mod51Config
var c53: Variant = null


static func from(cfg: Variant) -> Mod56Config:
	var c := Mod56Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.c51 = Mod51Config.from(c.raw)
	var M: Variant = Mod56Keys.get_script_at(Mod56Keys.M53_CONFIG)
	if M != null and Mod56Keys.has53():
		c.c53 = M.from(c.raw)
	return c


static func without(off: Array) -> Mod56Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func off_keys() -> Array[String]:
	var out: Array[String] = c51.off_keys()
	if c53 != null and c53.c31 != null:
		for k in c53.c31.off_keys():
			if not out.has(String(k)):
				out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod56Keys.VERSION, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod56Config:
	return from(d.get("raw", {}))
