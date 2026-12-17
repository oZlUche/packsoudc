## MOD-30：四个开关的有效值与原因。没写 = 原版（开）；写 false 关；非布尔只停本项（invalid）；原选单不在 = 全关 absent；
## 未知键原样留、不启用。规则层不读开发设置。
class_name Mod30Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod30Keys.VERSION


static func from(raw: Variant, have: Variant = null) -> Mod30Config:
	var c := Mod30Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod30Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	var here := Mod30Keys.present() if have == null else bool(have)
	for key in Mod30Keys.ORDER:
		var want := bool(Mod30Keys.entry(key)["default"])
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


static func without(off: Array) -> Mod30Config:
	var raw := {}
	for key in off:
		raw[String(key)] = false
	return from(raw)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


## 动作 [param act] 被本表停了的原因（"" = 没停或不归本表）
func why_off(act: String) -> String:
	var key := Mod30Keys.key_of(act)
	if key == &"" or on(key):
		return ""
	return String(reasons.get(key, "disabled"))


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod30Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod30Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod30Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod30Keys.VERSION))
	return c
