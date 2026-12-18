## MOD-11：加工加工与分档制作的开关解析（纯函数，规则层不读开发设置；开发覆盖由宿主读好再传入）。
##
## 每个键输出：规则配置值（按原版 [method ItemAffixes.process_open] / [method StandardCraft.tier_row] 解析，缺字段、坏值照原版）、
## 开发覆盖、最终值与原因。开发覆盖只能关，不能开：注入「开」不绕过原配置。
## [method rules_for]：把最终值写回规则表副本，交原有服务自己拦（报价、提交、标准制作），宿主不另写一套判断。
class_name Mod11WorkshopSwitches
extends RefCounted

const VERSION := 1

const REFRESH := "workshop.refresh"
const FILL := "workshop.fill"
const TRANSFER := "workshop.transfer"
const FIRST_LOCK := "workshop.first_lock"     # 无锁件首次付费刷新（会锁位）；已锁件原位刷新不受它管
const TIER_PREFIX := "workshop.tier."         # + 稀有度 0..4（标准制作那一档）

const TIERS: Array[int] = [0, 1, 2, 3, 4]

const WHY_ON := ""
const WHY_RULE_OFF := "rule_off"     # 原配置关（含坏值按原版判关）
const WHY_DEV_OFF := "dev_off"       # 开发覆盖关
const WHY_DEV_BAD := "dev_bad"       # 覆盖值不是真假：忽略，照规则

const PROCESS: Dictionary = {REFRESH: "refresh", FILL: "fill", TRANSFER: "transfer"}


static func tier_key(rarity: int) -> String:
	return TIER_PREFIX + str(rarity)


static func keys() -> Array[String]:
	var out: Array[String] = [REFRESH, FILL, TRANSFER, FIRST_LOCK]
	for t in TIERS:
		out.append(tier_key(t))
	return out


## 解析。[param affix_rules] / [param craft_rules]：原规则表（不改）；[param dev]：键 → 真假（开发覆盖，可缺）
static func resolve(affix_rules: Dictionary, craft_rules: Dictionary, dev: Variant = {}) -> Dictionary:
	var d: Dictionary = dev if dev is Dictionary else {}
	var rows := {}
	for key in keys():
		var rule := true
		var src := ""
		if PROCESS.has(key):
			rule = ItemAffixes.process_open(String(PROCESS[key]), affix_rules)
			src = "affix_rules.process_open.%s" % PROCESS[key] if affix_rules.has("process_open") else "affix_rules.process_open (absent = open)"
		elif key.begins_with(TIER_PREFIX):
			var row := StandardCraft.tier_row(int(key.trim_prefix(TIER_PREFIX)), craft_rules)
			rule = bool(row.get("on", false)) if row.get("on", false) is bool else false
			src = "craft_rules.tiers.%s.on" % key.trim_prefix(TIER_PREFIX)
		else:
			src = "(no rule: original always allows)"
		var r := {"rule": rule, "rule_src": src, "dev": null, "final": rule, "why": WHY_ON if rule else WHY_RULE_OFF, "note": ""}
		if d.has(key):
			if d[key] is bool:
				r["dev"] = d[key]
				if not d[key] and rule:
					r["final"] = false
					r["why"] = WHY_DEV_OFF
			else:
				r["note"] = WHY_DEV_BAD
		rows[key] = r
	var unknown := {}
	for k in d:
		if not rows.has(String(k)):
			unknown[String(k)] = d[k]
	return {"version": VERSION, "keys": rows, "unknown": unknown}


static func on(cfg: Dictionary, key: String) -> bool:
	var rows: Dictionary = cfg.get("keys", {})
	return bool(rows[key]["final"]) if rows.has(key) else true


static func why(cfg: Dictionary, key: String) -> String:
	var rows: Dictionary = cfg.get("keys", {})
	return String(rows[key]["why"]) if rows.has(key) else WHY_ON


## 把最终值写回规则表副本：process_open 三项、各档 on（只会关，不会把原本关的打开）。原表不动
static func rules_for(cfg: Dictionary, affix_rules: Dictionary, craft_rules: Dictionary) -> Dictionary:
	var a := affix_rules.duplicate(true)
	var c := craft_rules.duplicate(true)
	var changed_a := false
	var po := {}
	for key in PROCESS:
		po[PROCESS[key]] = on(cfg, key)
		if not on(cfg, key) and ItemAffixes.process_open(String(PROCESS[key]), affix_rules):
			changed_a = true
	if changed_a:
		var orig: Variant = affix_rules.get("process_open", {})
		if orig is Dictionary:
			for k in orig:
				if not po.has(String(k)):
					po[String(k)] = orig[k]
		a["process_open"] = po
	var tiers: Variant = c.get("tiers", {})
	if tiers is Dictionary:
		for t in TIERS:
			var row: Variant = (tiers as Dictionary).get(str(t), null)
			if row is Dictionary and not on(cfg, tier_key(t)) and bool((row as Dictionary).get("on", false)):
				(row as Dictionary)["on"] = false
	return {"affix": a, "craft": c}
