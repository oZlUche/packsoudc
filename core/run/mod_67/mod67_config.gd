## MOD-67：路线报价一键的有效值，另把 MOD-24 的九键原样交给 Mod24Config（按路径取）。
## 没写 = 原版（开）；写 false 关；非布尔只停本项（invalid）；原演练不在 = absent；未知键原样留、不启用。
## MOD-24 不在时它的键记为待接（[constant Mod67Keys.WHY_ABSENT]），照原演练。规则层不读开发设置。
class_name Mod67Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod67Keys.VERSION
var c24: Variant = null          # Mod24Config（MOD-24 不在 = null）


static func from(cfg: Variant, have: Variant = null) -> Mod67Config:
	var c := Mod67Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if not Mod67Keys.has(StringName(String(k))) and not String(k) in Mod67Keys.M24_ORDER:
			c.unknown[String(k)] = c.raw[k]
	var here := Mod67Keys.present() if have == null else bool(have)
	for key in Mod67Keys.ORDER:
		var eff := bool(Mod67Keys.entry(key)["default"])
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
	var C: Variant = Mod67Keys.m24_config()
	if C != null:
		var sub := {}
		for k in Mod67Keys.M24_ORDER:
			if c.raw.has(k):
				sub[k] = c.raw[k]
		c.c24 = C.from(sub)
	return c


static func without(off: Array) -> Mod67Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	return "" if on(key) else String(reasons.get(key, "disabled"))


func has24() -> bool:
	return c24 != null


## 写了但 MOD-24 不在、没生效的键：{键: 原因}
func pending() -> Dictionary:
	var out := {}
	if has24():
		return out
	for k in Mod67Keys.M24_ORDER:
		if raw.has(k):
			out[k] = Mod67Keys.WHY_ABSENT
	return out


## 全部关着的键（本卡 + MOD-24）
func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod67Keys.ORDER:
		if not on(key):
			out.append(String(key))
	if has24():
		for k in Mod67Keys.M24_ORDER:
			if not bool(c24.on(StringName(k))):
				out.append(k)
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod67Keys.ORDER:
		var v: Variant = "invalid"
		if sources.get(key, "") != "invalid":
			v = bool(raw.get(String(key), true))
		keys[String(key)] = v
	return {"version": version, "keys": keys, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod67Config:
	var c := from(d.get("raw", {}) if d.get("raw") is Dictionary else {})
	c.version = int(d.get("version", Mod67Keys.VERSION))
	return c
