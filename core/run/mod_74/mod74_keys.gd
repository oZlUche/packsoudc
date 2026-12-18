## MOD-74：预查里的两项各一个键（纯函数，配置与开发覆盖由宿主读好再传入）。
## [constant DOUBLE_KEY] 管 08P2 一次预查两槽，[constant RANGE_KEY] 管 08S4 区间显示。语义同 Mod22AppraiserKeys：
## 未配置 = 原版（开）；真假照用；坏值只停这一项；开发覆盖只能关。两项互不依赖，也不替代 MOD-22 的预查总键。
class_name Mod74Keys
extends RefCounted

const VERSION := 1

const DOUBLE_KEY := "appraiser.check_double"
const RANGE_KEY := "appraiser.check_range"
const KEYS: Array[String] = [DOUBLE_KEY, RANGE_KEY]

const WHY_ON := ""
const WHY_CFG_OFF := "cfg_off"
const WHY_BAD := "bad_value"
const WHY_DEV_OFF := "dev_off"
const NOTE_DEV_BAD := "dev_bad"


static func resolve(cfg: Variant, dev: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	var d: Dictionary = dev if dev is Dictionary else {}
	var rows := {}
	for key in KEYS:
		var r := {"set": c.has(key), "value": c.get(key, null), "dev": null, "final": true, "why": WHY_ON, "notes": []}
		if c.has(key):
			if c[key] is bool:
				r["final"] = bool(c[key])
				r["why"] = WHY_ON if bool(c[key]) else WHY_CFG_OFF
			else:
				r["final"] = false
				r["why"] = WHY_BAD
		if d.has(key):
			if d[key] is bool:
				r["dev"] = d[key]
				if not d[key] and bool(r["final"]):
					r["final"] = false
					r["why"] = WHY_DEV_OFF
			else:
				(r["notes"] as Array).append(NOTE_DEV_BAD)
		rows[key] = r
	return {"version": VERSION, "keys": rows}


static func on(res: Dictionary, key: String) -> bool:
	var rows: Dictionary = res.get("keys", {})
	return bool(rows[key]["final"]) if rows.has(key) else true


static func why(res: Dictionary, key: String) -> String:
	var rows: Dictionary = res.get("keys", {})
	return String(rows[key]["why"]) if rows.has(key) else WHY_ON
