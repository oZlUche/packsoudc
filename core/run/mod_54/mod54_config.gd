## MOD-54：一份原始表（另可带开发覆盖）并排解析成 MOD-38 的 dodge.rat（Mod38RatKeys.resolve：坏值只停本项、开发覆盖只收紧）
## 与 MOD-31 配置（按路径取；不在 = null，本层只拒）。
class_name Mod54Config
extends RefCounted

const K38 := preload("res://core/run/mod_38/mod38_rat_keys.gd")

var raw: Dictionary = {}
var dev: Dictionary = {}
var res38: Dictionary = {}
var c31: Variant = null


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod54Config:
	var c := Mod54Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.res38 = K38.resolve(c.raw, c.dev)
	var M: Variant = Mod54Keys.get_script_at(Mod54Keys.M31_CONFIG)
	if M != null:
		c.c31 = M.from(c.raw)
	return c


static func without(off: Array) -> Mod54Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func rat_on() -> bool:
	return K38.on(res38)


func off_keys() -> Array[String]:
	var out: Array[String] = []
	if not rat_on():
		out.append(K38.KEY)
	if c31 != null:
		for k in c31.off_keys():
			out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod54Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod54Config:
	return from(d.get("raw", {}), d.get("dev", {}))
