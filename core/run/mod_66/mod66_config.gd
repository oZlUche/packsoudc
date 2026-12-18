## MOD-66：原地再挑战一键的有效值，另把 MOD-30 的四键原样交给 Mod30Config（按路径取）。
## 没写 = 原版（开）；写 false 关；非布尔只停本项（invalid）；原演练不在 = absent；未知键原样留、不启用。
## MOD-30 不在时它的键记为待接（[constant Mod66Keys.WHY_ABSENT]），选单照原版。规则层不读开发设置。
class_name Mod66Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod66Keys.VERSION
var c30: Variant = null          # Mod30Config（MOD-30 不在 = null）


static func from(cfg: Variant, have: Variant = null) -> Mod66Config:
	var c := Mod66Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if not Mod66Keys.has(StringName(String(k))) and not String(k) in Mod66Keys.M30_ORDER:
			c.unknown[String(k)] = c.raw[k]
	var here := Mod66Keys.present() if have == null else bool(have)
	for key in Mod66Keys.ORDER:
		var eff := bool(Mod66Keys.entry(key)["default"])
		var source := "default"
		var reason := ""
		if c.raw.has(String(key)):
			var v: Variant = c.raw[String(key)]
			if v is bool:
				eff = v
				source = "key"
				reason = "" if v else "disabled"
			else:
				eff = false
				source = "invalid"
				reason = "invalid"
		if not here:
			eff = false
			reason = "absent"
		c.effective[key] = eff
		c.sources[key] = source
		c.reasons[key] = reason
	var C: Variant = Mod66Keys.m30_config()
	if C != null:
		var sub := {}
		for k in Mod66Keys.M30_ORDER:
			if c.raw.has(k):
				sub[k] = c.raw[k]
		c.c30 = C.from(sub)
	return c


static func without(off: Array) -> Mod66Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	return "" if on(key) else String(reasons.get(key, "disabled"))


func has30() -> bool:
	return c30 != null


## 写了但 MOD-30 不在、没生效的键：{键: 原因}
func pending() -> Dictionary:
	var out := {}
	if has30():
		return out
	for k in Mod66Keys.M30_ORDER:
		if raw.has(k):
			out[k] = Mod66Keys.WHY_ABSENT
	return out


## 全部关着的键（本卡 + MOD-30）
func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod66Keys.ORDER:
		if not on(key):
			out.append(String(key))
	if has30():
		for k in c30.off_keys():
			out.append(String(k))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod66Keys.ORDER:
		var v: Variant = "invalid"
		if sources.get(key, "") != "invalid":
			v = bool(raw.get(String(key), true))
		keys[String(key)] = v
	return {"version": version, "keys": keys, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod66Config:
	var c := from(d.get("raw", {}) if d.get("raw") is Dictionary else {})
	c.version = int(d.get("version", Mod66Keys.VERSION))
	return c
