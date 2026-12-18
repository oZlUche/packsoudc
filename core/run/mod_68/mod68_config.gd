## MOD-68：换件一键的有效值，另把 MOD-22 的两键原样交给 Mod22AppraiserKeys.resolve（按路径取）。
## 没写 = 原版（开）；写 false 关；非布尔只停本项（invalid）；原演练不在 = absent；未知键原样留、不启用。
## MOD-22 不在时它的键记为待接（[constant Mod68Keys.WHY_ABSENT]），鉴定照原演练。规则层不读开发设置。
class_name Mod68Config
extends RefCounted

var raw: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod68Keys.VERSION
var res22: Dictionary = {}       # Mod22AppraiserKeys.resolve 的结果（MOD-22 不在 = {}）
var have22 := false


static func from(cfg: Variant, have: Variant = null) -> Mod68Config:
	var c := Mod68Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if not Mod68Keys.has(StringName(String(k))) and not String(k) in Mod68Keys.M22_ORDER:
			c.unknown[String(k)] = c.raw[k]
	var here := Mod68Keys.present() if have == null else bool(have)
	for key in Mod68Keys.ORDER:
		var eff := bool(Mod68Keys.entry(key)["default"])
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
	var K: Variant = Mod68Keys.m22_keys()
	c.have22 = K != null
	if c.have22:
		var sub := {}
		for k in Mod68Keys.M22_ORDER:
			if c.raw.has(k):
				sub[k] = c.raw[k]
		c.res22 = K.resolve(sub)
	return c


static func without(off: Array) -> Mod68Config:
	var d := {}
	for k in off:
		d[String(k)] = false
	return from(d)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func why_off(key: StringName) -> String:
	return "" if on(key) else String(reasons.get(key, "disabled"))


## 写了但 MOD-22 不在、没生效的键：{键: 原因}
func pending() -> Dictionary:
	var out := {}
	if have22:
		return out
	for k in Mod68Keys.M22_ORDER:
		if raw.has(k):
			out[k] = Mod68Keys.WHY_ABSENT
	return out


## 全部关着的键（本卡 + MOD-22）
func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod68Keys.ORDER:
		if not on(key):
			out.append(String(key))
	if have22:
		var K: Variant = Mod68Keys.m22_keys()
		for k in Mod68Keys.M22_ORDER:
			if not bool(K.on(res22, k)):
				out.append(k)
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod68Keys.ORDER:
		var v: Variant = "invalid"
		if sources.get(key, "") != "invalid":
			v = bool(raw.get(String(key), true))
		keys[String(key)] = v
	return {"version": version, "keys": keys, "raw": raw.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod68Config:
	var c := from(d.get("raw", {}) if d.get("raw") is Dictionary else {})
	c.version = int(d.get("version", Mod68Keys.VERSION))
	return c
