## MOD-34：假退资格与借势回耐的两个独立键（纯函数；配置与开发覆盖由宿主读好再传入）。
##
## [constant FEINT_KEY] 管新的假退（01S4，键名沿用 MOD-30），[constant LEAN_KEY] 管借势每次闪过回的耐力。
## 未配置 = 沿原版（开）；配置真假 = 照用；坏值（不是真假）只停这一项；开发覆盖只能关。
## 不按开关补牌：没持 01S4 或借势，开着也没有。关假退不把旧选择改成普通开战；关借势不取消必闪。
class_name Mod34FeintKeys
extends RefCounted

const VERSION := 1

const FEINT_KEY := "action.feint"
const LEAN_KEY := "dodge.lean"
const KEYS: Array[String] = [FEINT_KEY, LEAN_KEY]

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
