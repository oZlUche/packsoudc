## MOD-28：偷取两项的独立键（纯函数；配置与开发覆盖由宿主读好再传入）。
##
## [constant EYE_KEY] 管 01P5 眼力的二选一，[constant MARK_KEY] 管暗记的首件占格预告。
## 未配置 = 沿原版（开）；配置真假 = 照用；坏值（不是真假）只停这一项；开发覆盖只能收紧。
## 开着也不补资格：没持眼力、没有暗记、敌情隐藏照原规则。两键互不依赖。
class_name Mod28TheftKeys
extends RefCounted

const VERSION := 1

const EYE_KEY := "theft.eye_choice"
const MARK_KEY := "theft.mark_preview"
const KEYS: Array[String] = [EYE_KEY, MARK_KEY]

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
