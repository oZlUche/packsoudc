## MOD-45：一份原始开关表拆给两边：采集四键交 [Mod21Config]，熬汤两键交 MOD-36 的配置（按路径载入）。
## 两边各管自己的缺键 / 显式关；坏值（非布尔）一律只停本项；MOD-36 不在 = 熬汤两键 absent。两边都不认的键原样留、不启用。
class_name Mod45Config
extends RefCounted

var c21: Mod21Config
var c36: Variant = null       # Mod36Config（MOD-36 不在 = null）
var unknown: Dictionary = {}
var version: int = Mod45Keys.VERSION


static func from(raw: Variant) -> Mod45Config:
	var c := Mod45Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	var r21 := {}
	var r36 := {}
	for k in src:
		var key := StringName(String(k))
		if Mod45Keys.of21(key):
			r21[String(k)] = src[k]
		elif Mod45Keys.of36(key):
			r36[String(k)] = src[k]
		else:
			c.unknown[String(k)] = src[k]
	c.c21 = _strict(Mod21Config.from(r21))
	var cs: Variant = Mod45Keys.m36(Mod45Keys.M36_CONFIG)
	if cs != null:
		c.c36 = cs.from(r36)
	else:
		c.unknown.merge(r36)
	return c


## 坏值只停本项（35～37 答复的新卡口径）：MOD-21 原表把坏值当原版开着，这里改成关、原因 invalid
static func _strict(c: Mod21Config) -> Mod21Config:
	for key in Mod21Keys.ORDER:
		if String(c.sources.get(key, "")) == "invalid":
			c.effective[key] = false
			if String(c.reasons.get(key, "")) != "absent":
				c.reasons[key] = "invalid"
	return c


static func without(off: Array) -> Mod45Config:
	var raw := {}
	for key in off:
		raw[String(key)] = false
	return from(raw)


func ready36() -> bool:
	return c36 != null


func on(key: StringName) -> bool:
	if Mod45Keys.of21(key):
		return c21.on(key)
	if Mod45Keys.of36(key):
		return c36 != null and bool(c36.on(key))
	return false


func reason(key: StringName) -> String:
	if Mod45Keys.of21(key):
		return String(c21.reasons.get(key, ""))
	if Mod45Keys.of36(key):
		return "absent" if c36 == null else String(c36.reasons.get(key, ""))
	return "unknown"


func off_keys() -> Array[String]:
	var out: Array[String] = []
	for key in Mod45Keys.ORDER:
		if not on(key):
			out.append(String(key))
	return out


## {key: {on, reason}}
func table() -> Dictionary:
	var out := {}
	for key in Mod45Keys.ORDER:
		out[String(key)] = {"on": on(key), "reason": reason(key)}
	return out


func to_dict() -> Dictionary:
	return {"version": version, "mod21": c21.to_dict(), "mod36": c36.to_dict() if c36 != null else {},
		"unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod45Config:
	var c := Mod45Config.new()
	c.c21 = _strict(Mod21Config.from_dict(d["mod21"]) if d.get("mod21") is Dictionary else Mod21Config.from({}))
	var cs: Variant = Mod45Keys.m36(Mod45Keys.M36_CONFIG)
	if cs != null:
		c.c36 = cs.from_dict(d["mod36"]) if d.get("mod36") is Dictionary and not (d["mod36"] as Dictionary).is_empty() else cs.from({})
	c.unknown = (d.get("unknown", {}) as Dictionary).duplicate(true) if d.get("unknown") is Dictionary else {}
	c.version = int(d.get("version", Mod45Keys.VERSION))
	return c
