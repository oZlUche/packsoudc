## MOD-47：一份原始开关表拆给两边：行动四键交 MOD-30 的配置（按路径载入），牌与休息八键交 [Mod31Config]。
## 两边各管缺键 / 显式关 / 坏值（非布尔只停本项）；MOD-30 不在 = 行动四键 absent。两边都不认的键原样留、不启用。
## 原候选总开关（选单快照的 on）不在本表：由调用方在 ctx 里给，关着整页照旧版。
class_name Mod47Config
extends RefCounted

var c30: Variant = null      # Mod30Config（MOD-30 不在 = null）
var c31: Mod31Config
var unknown: Dictionary = {}
## MOD-30 不在时收到 / 读到的行动设置，按 Mod30Config.to_dict 的格式原样留（keys 里缺键、坏值、显式关各照原样）；
## 只影响可用性（行动键 absent），存档照写，MOD-30 回来后按原键重新解析。QA-Entrust-Coverage#qa-1901
var held30: Dictionary = {}
var version: int = Mod47Keys.VERSION


static func from(raw: Variant) -> Mod47Config:
	var c := Mod47Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	var r30 := {}
	var r31 := {}
	for k in src:
		var key := StringName(String(k))
		if Mod47Keys.of30(key):
			r30[String(k)] = src[k]
		elif Mod47Keys.of31(key):
			r31[String(k)] = src[k]
		else:
			c.unknown[String(k)] = src[k]
	c.c31 = Mod31Config.from(r31)
	var cs: Variant = Mod47Keys.m30(Mod47Keys.M30_CONFIG)
	if cs != null:
		c.c30 = cs.from(r30)
	else:
		c.held30 = {"keys": r30}
	return c


static func without(off: Array) -> Mod47Config:
	var raw := {}
	for key in off:
		raw[String(key)] = false
	return from(raw)


func ready30() -> bool:
	return c30 != null


func on(key: StringName) -> bool:
	if Mod47Keys.of30(key):
		return c30 != null and bool(c30.on(key))
	if Mod47Keys.of31(key):
		return c31.on(key)
	return false


func reason(key: StringName) -> String:
	if Mod47Keys.of30(key):
		return "absent" if c30 == null else String(c30.reasons.get(key, ""))
	if Mod47Keys.of31(key):
		return String(c31.reasons.get(key, ""))
	return "unknown"


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod47Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


func table() -> Dictionary:
	var out := {}
	for key in Mod47Keys.ORDER:
		out[String(key)] = {"on": on(key), "reason": reason(key)}
	return out


func to_dict() -> Dictionary:
	return {"version": version, "mod30": c30.to_dict() if c30 != null else held30.duplicate(true), "mod31": c31.to_dict(),
		"unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod47Config:
	var c := Mod47Config.new()
	c.c31 = Mod31Config.from_dict(d["mod31"]) if d.get("mod31") is Dictionary else Mod31Config.from({})
	c.unknown = (d.get("unknown", {}) as Dictionary).duplicate(true) if d.get("unknown") is Dictionary else {}
	# 行动设置：mod30 子表 + 旧档不在期间误放进 unknown 的行动键（子表里已有的键为准），一并按原键交回
	var m30: Dictionary = (d["mod30"] as Dictionary).duplicate(true) if d.get("mod30") is Dictionary else {}
	var keys: Dictionary = (m30["keys"] as Dictionary) if m30.get("keys") is Dictionary else {}
	for k in c.unknown.keys():
		if Mod47Keys.of30(StringName(String(k))):
			if not keys.has(String(k)):
				keys[String(k)] = c.unknown[k]
			c.unknown.erase(k)
	if not keys.is_empty() or m30.has("keys"):
		m30["keys"] = keys
	var cs: Variant = Mod47Keys.m30(Mod47Keys.M30_CONFIG)
	if cs != null:
		c.c30 = cs.from_dict(m30)
	else:
		c.held30 = m30
	c.version = int(d.get("version", Mod47Keys.VERSION))
	return c
