## MOD-22：鉴宝的两个独立键（纯函数；配置与开发覆盖由宿主读好再传入，规则层不读设置）。
##
## [constant CHECK_KEY] 管新的预查（08P 系列的 check），[constant APPRAISE_KEY] 管新的鉴定（每趟一次的 appraise 与 08S3 另看一件）。
## 未配置 = 沿原版（开）；配置真假 = 照用；坏值（不是真假）只停这一项。开发覆盖只能关，不能开。
## 两个键互不依赖：鉴定关着照样能预查，预查关着照样能鉴定。关掉只拦新操作，已有记录、已揭晓的待选照原规则收尾。
class_name Mod22AppraiserKeys
extends RefCounted

const VERSION := 1

const CHECK_KEY := "appraiser.check"
const APPRAISE_KEY := "appraiser.appraise"
const KEYS: Array[String] = [CHECK_KEY, APPRAISE_KEY]

const WHY_ON := ""
const WHY_CFG_OFF := "cfg_off"
const WHY_BAD := "bad_value"
const WHY_DEV_OFF := "dev_off"
const NOTE_DEV_BAD := "dev_bad"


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
