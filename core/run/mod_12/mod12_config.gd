## MOD-12：这一趟冻结的遭遇开关（[Mod12Keys] 的有效值与原因）。
##
## 组合入口读一次就冻结；存进本趟 module_inputs（[method Mod12Run.stamp]），续玩、读档按快照。
## 规则：写了键取键；没写看旧键（只有借包的 expedition_bags，非布尔 = 关）；都没有 = 默认开。新键写了非布尔：沿用原基线（开），原因 invalid。
## 本版不在的项一律关、原因 absent（配置值照记）。未知键原样保留。
class_name Mod12Config
extends RefCounted

var configured: Dictionary = {}
var effective: Dictionary = {}
var reasons: Dictionary = {}
var sources: Dictionary = {}
var unknown: Dictionary = {}
var version: int = Mod12Keys.VERSION


static func from(raw: Variant) -> Mod12Config:
	var c := Mod12Config.new()
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	for k in src:
		var name := String(k)
		if not Mod12Keys.has(StringName(name)) and Mod12Keys.from_legacy(name) == &"":
			c.unknown[name] = src[k]
	for key in Mod12Keys.ORDER:
		var want := true
		var source := "default"
		var reason := ""
		var legacy := String(Mod12Keys.entry(key).get("legacy", ""))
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
	for key in Mod12Keys.ORDER:
		var eff: bool = c.configured[key]
		if not Mod12Keys.present(key):
			eff = false
			c.reasons[key] = "absent"
		elif eff:
			for dep in Mod12Keys.deps_of(key):
				if not bool(c.effective.get(dep, false)):
					eff = false
					c.reasons[key] = "requires:" + String(dep)
					break
		c.effective[key] = eff
	return c


func on(key: StringName) -> bool:
	return bool(effective.get(key, false))


## 统一查询：允许与原因、依赖、负责服务、存档归属、是否要共享次数、本版在不在
func query(key: StringName) -> Dictionary:
	var e := Mod12Keys.entry(key)
	if e.is_empty():
		return {"key": String(key), "known": false, "enabled": false, "reason": "unknown"}
	var r := String(reasons.get(key, ""))
	return {"key": String(key), "known": true, "present": Mod12Keys.present(key), "configured": bool(configured.get(key, true)),
		"enabled": on(key), "reason": "" if on(key) and r == "invalid" else r, "invalid": sources.get(key, "") == "invalid",
		"source": String(sources.get(key, "default")), "deps": e.get("deps", []), "owner": e.get("owner", ""),
		"save": e.get("save", ""), "pool": e.get("pool", ""), "card": e.get("card", "")}


func disabled() -> Array[StringName]:
	var out: Array[StringName] = []
	for key in Mod12Keys.ORDER:
		if not on(key):
			out.append(key)
	return out


func to_dict() -> Dictionary:
	var keys := {}
	for key in Mod12Keys.ORDER:
		var v: Variant = "invalid"
		if sources.get(key, "") != "invalid":
			v = bool(configured[key])
		keys[String(key)] = v
	return {"version": version, "keys": keys, "unknown": unknown.duplicate(true)}


static func from_dict(d: Dictionary) -> Mod12Config:
	var raw: Dictionary = (d.get("keys", {}) as Dictionary).duplicate(true) if d.get("keys") is Dictionary else {}
	var extra: Dictionary = d.get("unknown", {}) if d.get("unknown") is Dictionary else {}
	for k in extra:
		if not raw.has(k):
			raw[k] = extra[k]
	var c := from(raw)
	c.version = int(d.get("version", Mod12Keys.VERSION))
	return c
