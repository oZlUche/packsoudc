## MOD-16：每趟借包的开关解析（纯函数，规则层不读开发设置；开发覆盖由宿主读好再传入）。
##
## 键 [constant KEY] 映射原版的候选开关 [member GameSettings.expedition_bags]（默认关）。每次给出：原配置值、开发覆盖、
## 配置结论，再叠本次的资格（三名基础角色之一、不是教程章），得到这一页给不给借包的有效值与原因。
## 开发覆盖只能关，不能开：注入「开」不绕过原配置，也不绕过角色和教程。
## 原版的借包实例标记（[constant ItemInstance.LOAN_KEY]）凭实例认，归还、禁卖、禁拆都不读这里（见 MOD-12 的 L1-19 对照）。
class_name Mod16LoanKeys
extends RefCounted

const VERSION := 1

const KEY := "encounter.borrow_bags"
const LEGACY := "settings.expedition_bags"
## 原服务所在文件（这一版没有 = 缺了，整项关）
const SERVICE := "res://core/run/p07/p07_expedition_bags.gd"

const WHY_ON := ""
const WHY_ABSENT := "absent"         # 这一版没有借包服务
const WHY_RULE_OFF := "rule_off"     # 原配置关（含坏值按原版判关）
const WHY_DEV_OFF := "dev_off"       # 开发覆盖关
const WHY_ROLE := "role"             # 不是三名基础角色之一（或没选角色）
const WHY_TUTORIAL := "tutorial"     # 教程章不借
const NOTE_DEV_BAD := "dev_bad"      # 覆盖值不是真假：忽略，照原配置
const NOTE_RULE_BAD := "rule_bad"    # 原配置值不是真假：按原版默认关


static func present() -> bool:
	return ResourceLoader.exists(SERVICE)


## 配置结论（不看角色和章）。[param legacy]：原配置值（通常是 settings.expedition_bags，可缺可坏）；[param dev]：键 → 真假
static func resolve(legacy: Variant, dev: Variant = {}) -> Dictionary:
	var d: Dictionary = dev if dev is Dictionary else {}
	var r := {"version": VERSION, "key": KEY, "legacy_src": LEGACY, "rule": false, "dev": null, "final": false,
		"why": WHY_RULE_OFF, "notes": []}
	if not present():
		r["why"] = WHY_ABSENT
		return r
	if legacy is bool:
		r["rule"] = legacy
	elif legacy != null:
		(r["notes"] as Array).append(NOTE_RULE_BAD)
	r["final"] = bool(r["rule"])
	r["why"] = WHY_ON if bool(r["rule"]) else WHY_RULE_OFF
	if d.has(KEY):
		if d[KEY] is bool:
			r["dev"] = d[KEY]
			if not d[KEY] and bool(r["final"]):
				r["final"] = false
				r["why"] = WHY_DEV_OFF
		else:
			(r["notes"] as Array).append(NOTE_DEV_BAD)
	return r


## 这一页的有效值：配置结论 + 资格。{"on", "why", "cfg", "ch", "tutorial", "applies"}
static func effective(cfg: Dictionary, ch: CharacterDef, tutorial: bool) -> Dictionary:
	var applies := present() and P07ExpeditionBags.applies(ch)
	var out := {"on": false, "why": String(cfg.get("why", WHY_RULE_OFF)), "cfg": cfg.duplicate(true),
		"ch": String(ch.id) if ch != null else "", "tutorial": tutorial, "applies": applies}
	if not bool(cfg.get("final", false)):
		return out
	if not applies:
		out["why"] = WHY_ROLE
	elif tutorial:
		out["why"] = WHY_TUTORIAL
	else:
		out["on"] = true
		out["why"] = WHY_ON
	return out


## 原版判定（[method P07ExpeditionBags.on]）在不加开发覆盖时应与 [method effective] 一致（测试对照用）
static func legacy_on(legacy: bool, ch: CharacterDef, tutorial: bool) -> bool:
	return P07ExpeditionBags.on(legacy, ch, tutorial)
