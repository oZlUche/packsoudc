## MOD-62：一份原始表（另可带开发覆盖）并排解析成 MOD-54 配置（dodge.rat + MOD-31 card.*）与本卡 combat.see_through。
class_name Mod62Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var c54: Mod54Config
var see: Dictionary = {}


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod62Config:
	var c := Mod62Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.c54 = Mod54Config.from(c.raw, c.dev)
	c.see = Mod62Keys.resolve(c.raw)
	return c


static func without(off: Array) -> Mod62Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func see_on() -> bool:
	return bool(see.get("on", true))


func see_why() -> String:
	return String(see.get("why", ""))


func off_keys() -> Array[String]:
	var out: Array[String] = c54.off_keys()
	if not see_on():
		out.append(Mod62Keys.KEY)
	return out


func to_dict() -> Dictionary:
	return {"version": Mod62Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod62Config:
	return from(d.get("raw", {}), d.get("dev", {}))
