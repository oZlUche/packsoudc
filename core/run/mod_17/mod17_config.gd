## MOD-17：这一趟（或这一次拖动）用的两个开关的有效值与原因。
##
## 写了键取键；没写 = 沿用旧设置值（[param legacy]：宿主从原候选开关读来交进来，规则层不读设置），旧值也没有 = 原默认关。
## 写了非布尔 = 沿用旧值 / 原默认，原因 invalid（坏值只停本项）。本版没有服务 = 关，原因 absent。未知键原样留。
## 角色、教程章等原资格仍由服务自己判（开着也只对马库斯本人）。
class_name Mod17Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod17Keys.VERSION


## [param legacy] = 旧设置键 → bool（如 {"marcus_guard": true}）；[param have] = 测试用：把某项当作在不在
static func from(raw: Variant, legacy: Dictionary = {}, have: Dictionary = {}) -> Mod17Config:
	var c := Mod17Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		if not Mod17Keys.has(StringName(String(k))):
			c.unknown[String(k)] = src[k]
	for key in Mod17Keys.ORDER:
		var e := Mod17Keys.entry(key)
		var base_on := bool(e["default"])
		var source := "default"
		var old: Variant = legacy.get(String(e["legacy"]), null)
		if old is bool:
			base_on = old
			source = "legacy"
		var want := base_on
		var reason := ""
		if src.has(String(key)):
			var v: Variant = src[String(key)]
			if v is bool:
				want = v
				source = "key"
			else:
				source = "invalid"
				reason = "invalid"
		if not want and reason == "":
			reason = "disabled"
		var eff := want
		if not bool(have.get(key, Mod17Keys.present(key))):
			eff = false
			reason = "absent"
		c.configured[key] = want
		c.sources[key] = source
		c.reasons[key] = reason
		c.effective[key] = eff
	return c


## 四种组合之一
static func pick(guard: bool, honor: bool, have: Dictionary = {}) -> Mod17Config:
	return from({String(Mod17Keys.GUARD): guard, String(Mod17Keys.HONOR): honor}, {}, have)


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


func query(key: StringName) -> Dictionary:
	var e := Mod17Keys.entry(key)
	if e.is_empty():
		return {"key": String(key), "known": false, "enabled": false, "reason": "unknown"}
	return {"key": String(key), "known": true, "present": Mod17Keys.present(key), "configured": bool(configured.get(key, false)),
		"enabled": on(key), "reason": String(reasons.get(key, "")), "source": String(sources.get(key, "default")),
		"legacy": e["legacy"], "owner": e["owner"], "save": e["save"], "needs": e["needs"], "card": e["card"]}


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod17Keys.ORDER:
		if sources.get(key, "") == "invalid":
			keys[String(key)] = "invalid"
		else:
			keys[String(key)] = bool(configured[key])
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


## 读回：快照里写的就是当时的有效配置值（不再看旧设置）；invalid 读回仍按原默认
static func from_dict(d: Dictionary) -> Mod17Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod17Keys.VERSION))
	return c
