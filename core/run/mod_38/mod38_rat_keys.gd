## MOD-38：游走计数与补层的独立键（纯函数；配置与开发覆盖由宿主读好再传入）。
##
## 未配置 = 沿原版（开）；配置真假 = 照用；坏值（不是真假）= 关；开发覆盖只能关，不能开。
## 关掉只停实付自主攻击的计数和补层：牌不删，固有一层、普通闪避和其他来源的层数照旧。不按开关补牌。
class_name Mod38RatKeys
extends RefCounted

const VERSION := 1
const KEY := "dodge.rat"

const WHY_ON := ""
const WHY_CFG_OFF := "cfg_off"
const WHY_BAD := "bad_value"
const WHY_DEV_OFF := "dev_off"
const NOTE_DEV_BAD := "dev_bad"


static func resolve(cfg: Variant, dev: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	var d: Dictionary = dev if dev is Dictionary else {}
	var r := {"set": c.has(KEY), "value": c.get(KEY, null), "dev": null, "final": true, "why": WHY_ON, "notes": []}
	if c.has(KEY):
		if c[KEY] is bool:
			r["final"] = bool(c[KEY])
			r["why"] = WHY_ON if bool(c[KEY]) else WHY_CFG_OFF
		else:
			r["final"] = false
			r["why"] = WHY_BAD
	if d.has(KEY):
		if d[KEY] is bool:
			r["dev"] = d[KEY]
			if not d[KEY] and bool(r["final"]):
				r["final"] = false
				r["why"] = WHY_DEV_OFF
		else:
			(r["notes"] as Array).append(NOTE_DEV_BAD)
	return {"version": VERSION, "key": r}


static func on(res: Dictionary) -> bool:
	return bool(res["key"]["final"]) if res.has("key") else true


static func why(res: Dictionary) -> String:
	return String(res["key"]["why"]) if res.has("key") else WHY_ON
