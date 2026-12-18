## MOD-78：卸货开关的有效值与原因。写了取键；没写 = 原版（开）；非布尔 = 只停本项（reason invalid）；
## 服务不在 = absent；未知键原样留。规则层不读开发设置。
class_name Mod78Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod78Keys.VERSION


static func from(raw: Variant, have: Variant = null) -> Mod78Config:
	var c := Mod78Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod78Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	var here := Mod78Keys.present() if have == null else bool(have)
	for key in Mod78Keys.ORDER:
		var want := bool(Mod78Keys.entry(key)["default"])
		var source := "default"
		var reason := ""
		if src.has(String(key)):
			var v: Variant = src[String(key)]
			if v is bool:
				want = v
				source = "key"
				if not want:
					reason = "disabled"
			else:
				want = false
				source = "invalid"
				reason = "invalid"
		var eff := want
		if not here:
			eff = false
			reason = "absent"
		c.configured[key] = want
		c.sources[key] = source
		c.reasons[key] = reason
		c.effective[key] = eff
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func why(key: StringName) -> String:
	return String(reasons.get(key, "absent"))


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod78Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod78Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod78Keys.VERSION))
	return c
