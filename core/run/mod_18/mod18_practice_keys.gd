## MOD-18：万神院两项马库斯演练的开关解析（纯函数，规则层不读开发设置；配置与开发覆盖由宿主读好再传入）。
##
## [constant GUARD_KEY] 管协防试摆（目录 ID marcus_guard），[constant HONOR_KEY] 管军功牌试摆（marcus_honor），各管各的。
## 未配置 = 沿原版（列不列只看原版资格）；配置真假 = 照用；坏值（不是真假）只停这一项。开发覆盖只能关，不能开。
## 「开」从不补资格：仍要原版资格（马库斯在、入口已接上），见 [method Mod18PracticeRules.allowed]。
class_name Mod18PracticeKeys
extends RefCounted

const VERSION := 1

const GUARD_KEY := "practice.marcus_guard"
const HONOR_KEY := "practice.marcus_honor"
const KEYS: Array[String] = [GUARD_KEY, HONOR_KEY]
## 键 → 目录 ID（原版 P07PantheonMarcus.GUARD / HONOR）
const IDS := {GUARD_KEY: &"marcus_guard", HONOR_KEY: &"marcus_honor"}

const WHY_ON := ""
const WHY_CFG_OFF := "cfg_off"     # 配置关
const WHY_BAD := "bad_value"       # 配置值坏：只停这一项
const WHY_DEV_OFF := "dev_off"     # 开发覆盖关
const NOTE_DEV_BAD := "dev_bad"    # 覆盖值不是真假：忽略


static func key_of(id: StringName) -> String:
	for k in IDS:
		if IDS[k] == id:
			return String(k)
	return ""


## 解析。[param cfg]：键 → 值（可缺可坏）；[param dev]：键 → 真假（开发覆盖，可缺）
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
