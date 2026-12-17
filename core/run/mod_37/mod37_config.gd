## MOD-37：两个开关（01P2 谈判加抵、01S2 讨个价支出）的有效值与原因。没写 = 原版（开）；写 false 关；非布尔只停本项（invalid）；原求饶账不在 = 全关 absent；
## 未知键原样留、不启用。规则层不读开发设置。
class_name Mod37Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod37Keys.VERSION


static func from(raw: Variant, have: Variant = null) -> Mod37Config:
	var c := Mod37Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod37Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	var here := Mod37Keys.present() if have == null else bool(have)
	for key in Mod37Keys.ORDER:
		var want := bool(Mod37Keys.entry(key)["default"])
		var source := "default"
		var reason := ""
		var eff := want
		if src.has(String(key)):
			var v: Variant = src[String(key)]
			if v is bool:
				want = v
				eff = v
				source = "key"
				if not v:
					reason = "disabled"
			else:
				source = "invalid"
				reason = "invalid"
				eff = false
		if not here:
			eff = false
			reason = "absent"
		c.configured[key] = want
		c.sources[key] = source
		c.reasons[key] = reason
		c.effective[key] = eff
	return c


static func without(off: Array) -> Mod37Config:
	var raw := {}
	for key in off:
		raw[String(key)] = false
	return from(raw)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


## 键 [param key] 关着的原因（"" = 开着）
func why_off(key: StringName) -> String:
	return "" if on(key) else String(reasons.get(key, "disabled"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod37Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod37Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod37Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod37Keys.VERSION))
	return c
