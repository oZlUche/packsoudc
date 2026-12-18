## MOD-06：这一趟冻结的地图开关（[Mod06Keys] 的有效值与原因）。
##
## 组合入口读一次配置就冻结，之后外部字典怎么变都不影响；同局续玩、回放用 [method to_dict] 的快照。
## 规则：独立键优先；没写独立键时取旧键（countdown / hunters / erosion，按宿主的旧含义，非布尔即关）；
## 都没写取默认（开）。独立键写了非布尔值算错误配置：不启用新候选，沿用原基线（开），原因记 invalid。
## 依赖关了，本项实际值关、原因 requires:<键>；不为任何项暗开依赖。未知键原样保留。
class_name Mod06Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod06Keys.VERSION


static func from(raw: Variant) -> Mod06Config:
	var c := Mod06Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		var name := String(k)
		if not Mod06Keys.has(StringName(name)) and Mod06Keys.from_legacy(name) == &"":
			c.unknown[name] = src[k]
	for key in Mod06Keys.ORDER:
		var want := true
		var source := "default"
		var reason := ""
		var legacy := String(Mod06Keys.entry(key).get("legacy", ""))
		if src.has(String(key)):
			var v: Variant = src[String(key)]
			if v is bool:
				want = v
				source = "key"
			else:
				source = "invalid"
				reason = "invalid"
		elif legacy != "" and src.has(legacy):
			var lv: Variant = src[legacy]
			want = lv is bool and lv
			source = "legacy:" + legacy
		c.configured[key] = want
		c.sources[key] = source
		if not want:
			reason = "disabled"
		c.reasons[key] = reason
	for key in Mod06Keys.ORDER:
		var eff: bool = c.configured[key]
		if eff:
			for dep in Mod06Keys.deps_of(key):
				if not bool(c.effective.get(dep, false)):
					eff = false
					c.reasons[key] = "requires:" + String(dep)
					break
		c.effective[key] = eff
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(key, true))


## 统一查询：允许与原因、依赖、阶段、负责服务
func query(key: StringName) -> Dictionary:
	var e := Mod06Keys.entry(key)
	if e.is_empty():
		return {"key": String(key), "known": false, "enabled": false, "reason": "unknown"}
	var r := String(reasons.get(key, ""))
	return {"key": String(key), "known": true, "configured": bool(configured.get(key, true)), "enabled": on(key),
		"reason": "" if on(key) and r == "invalid" else r, "invalid": sources.get(key, "") == "invalid",
		"source": String(sources.get(key, "default")), "deps": e.get("deps", []), "phase": e.get("phase", ""),
		"owner": e.get("owner", "")}


## 关掉的键（按依赖顺序）
func disabled() -> Array[StringName]:
	var out: Array[StringName] = []
	for key in Mod06Keys.ORDER:
		if not on(key):
			out.append(key)
	return out


## 给宿主既有开关（[constant RunState.SWITCH_INPUT]）的那几项：只写有旧键的，其他模块的开关原样并进来
func legacy_switches(base: Dictionary = {}) -> Dictionary:
	var out := base.duplicate(true)
	for key in Mod06Keys.ORDER:
		var legacy := String(Mod06Keys.entry(key).get("legacy", ""))
		if legacy != "":
			out[legacy] = on(key)
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod06Keys.ORDER:
		var v: Variant = "invalid"
		if sources.get(key, "") != "invalid":
			v = bool(configured[key])
		keys[String(key)] = v
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


## 读回快照：键表版本不同时只认登记过的键，其余并入未知，不丢
static func from_dict(d: Dictionary) -> Mod06Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod06Keys.VERSION))
	return c
