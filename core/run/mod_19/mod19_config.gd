## MOD-19：五个开关的有效值与原因，以及对某一份演练的资格（[method allowed]）。
## 写了键取键；没写 = 原版（开）；非布尔 = 原版（开），原因 invalid（坏值只停本项）；服务不在 = 全关 absent；未知键原样留。
## 资格 = 本表开 + 持有该项的牌（发现不看牌）；开着也不补牌。规则层不读开发设置。
class_name Mod19Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod19Keys.VERSION


static func from(raw: Variant, have: Variant = null) -> Mod19Config:
	var c := Mod19Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod19Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	var here := Mod19Keys.present() if have == null else bool(have)
	for key in Mod19Keys.ORDER:
		var want := bool(Mod19Keys.entry(key)["default"])
		var source := "default"
		var reason := ""
		if src.has(String(key)):
			var v: Variant = src[String(key)]
			if v is bool:
				want = v
				source = "key"
			else:
				source = "invalid"
				reason = "invalid"
		if not want:
			reason = "disabled"
		var eff := want
		if not here:
			eff = false
			reason = "absent"
		c.configured[key] = want
		c.sources[key] = source
		c.reasons[key] = reason
		c.effective[key] = eff
	return c


## 只关 [param off] 里这几项
static func without(off: Array) -> Mod19Config:
	var raw := {}
	for key in off:
		raw[String(key)] = false
	return from(raw)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


## 对这一份演练：{enabled, reason}（reason：disabled / absent / not_held / ""）
func allowed(p: Object, key: StringName) -> Dictionary:
	if not on(key):
		return {"enabled": false, "reason": String(reasons.get(key, "unknown"))}
	var card := String(Mod19Keys.entry(key).get("card", ""))
	if card != "" and (p == null or not bool(p.call("holds", card))):
		return {"enabled": false, "reason": "not_held"}
	return {"enabled": true, "reason": ""}


func ok(p: Object, key: StringName) -> bool:
	return bool(allowed(p, key)["enabled"])


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod19Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod19Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod19Keys.VERSION))
	return c
