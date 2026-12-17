## MOD-15：这一趟冻结的两个开关（[Mod15Keys] 的有效值与原因）。玩家可只看战前身家、只看战后实收、全看或都不看。
##
## 写了键取键；没写 = 默认开（沿用原基线）；写了非布尔 = 沿用原基线（开），原因 invalid。本版不在的项一律关、原因 absent。
## 有效 = 宿主原资格（候选开关、非教程章，由宿主判）且本表开。未知键原样保留。规则层不读开发设置。
class_name Mod15Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod15Keys.VERSION


## [param have] = 测试用：把某项当作在不在（键 → bool），用来配可计数替身；宿主不传
static func from(raw: Variant, have: Dictionary = {}) -> Mod15Config:
	var c := Mod15Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod15Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	for key in Mod15Keys.ORDER:
		var want := true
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
		if not bool(have.get(key, Mod15Keys.present(key))):
			eff = false
			reason = "absent"
		c.configured[key] = want
		c.sources[key] = source
		c.reasons[key] = reason
		c.effective[key] = eff
	return c


## 四种组合之一：wealth / receipt 各开关
static func pick(wealth: bool, receipt: bool, have: Dictionary = {}) -> Mod15Config:
	return from({String(Mod15Keys.WEALTH): wealth, String(Mod15Keys.RECEIPT): receipt}, have)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


## 统一查询：允许与原因、负责服务、存档归属、本版在不在
func query(key: StringName) -> Dictionary:
	var e := Mod15Keys.entry(key)
	if e.is_empty():
		return {"key": String(key), "known": false, "enabled": false, "reason": "unknown"}
	var r := String(reasons.get(key, ""))
	return {"key": String(key), "known": true, "present": Mod15Keys.present(key), "configured": bool(configured.get(key, true)),
		"enabled": on(key), "reason": "" if on(key) and r == "invalid" else r, "invalid": sources.get(key, "") == "invalid",
		"source": String(sources.get(key, "default")), "owner": e["owner"], "save": e["save"], "card": e["card"]}


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod15Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod15Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod15Keys.VERSION))
	return c
