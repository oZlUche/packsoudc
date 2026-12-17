## MOD-33：躲藏常驻概率与轻步额外层数的两个独立键（纯函数；配置与开发覆盖由宿主读好再传入）。
##
## [constant HIDE_KEY] 管 01P3 躲藏的常驻百分点，[constant LIGHT_KEY] 管轻步每份加的一层。
## 未配置 = 沿原版（开）；配置真假 = 照用；坏值（不是真假）只停这一项；开发覆盖只能关。
## 关效果不删牌：牌仍在手里，只是本场开战时不计；安德烈乌斯固有的一层与委托货都不受影响。供选归 MOD-31。
class_name Mod33DodgeKeys
extends RefCounted

const VERSION := 1

const HIDE_KEY := "dodge.hide"
const LIGHT_KEY := "dodge.light_step"
const KEYS: Array[String] = [HIDE_KEY, LIGHT_KEY]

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
