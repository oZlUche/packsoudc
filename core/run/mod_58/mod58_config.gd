## MOD-58：一份原始表（另可带开发覆盖）并排解析成 MOD-54 配置（dodge.rat + card.*）与 MOD-34 两键（action.feint、dodge.lean；
## 按路径取，不在 = 空表）。三者互不牵连：停假退仍可普通开战，停游走不删牌和固有层，停借势不取消必闪。
class_name Mod58Config
extends RefCounted

var raw: Dictionary = {}
var dev: Dictionary = {}
var c54: Mod54Config
var res34: Dictionary = {}


static func from(cfg: Variant, dev_cfg: Variant = {}) -> Mod58Config:
	var c := Mod58Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	c.dev = (dev_cfg as Dictionary).duplicate(true) if dev_cfg is Dictionary else {}
	c.c54 = Mod54Config.from(c.raw, c.dev)
	var K: Variant = Mod58Keys.get_script_at(Mod58Keys.M34_KEYS)
	if K != null:
		c.res34 = K.resolve(c.raw, c.dev)
	return c


static func without(off: Array) -> Mod58Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func feint_on() -> bool:
	var K: Variant = Mod58Keys.get_script_at(Mod58Keys.M34_KEYS)
	return K != null and bool(K.on(res34, K.FEINT_KEY))


func lean_on() -> bool:
	var K: Variant = Mod58Keys.get_script_at(Mod58Keys.M34_KEYS)
	return K == null or bool(K.on(res34, K.LEAN_KEY))


func off_keys() -> Array[String]:
	var out: Array[String] = c54.off_keys()
	var K: Variant = Mod58Keys.get_script_at(Mod58Keys.M34_KEYS)
	if K != null:
		for k in K.KEYS:
			if not bool(K.on(res34, k)) and not out.has(String(k)):
				out.append(String(k))
	return out


func to_dict() -> Dictionary:
	return {"version": Mod58Keys.VERSION, "raw": raw.duplicate(true), "dev": dev.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod58Config:
	return from(d.get("raw", {}), d.get("dev", {}))
