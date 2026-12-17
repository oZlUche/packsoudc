## MOD-05：营地服务与委托的开关键表与本趟冻结快照（纯数据，不读开发设置、不写存档）。
##
## 每个键登记：默认、硬依赖、所属服务、存档所有者、旧键对应。
## [method snapshot] 吃宿主给的配置（开发设置或测试注入，由宿主读好再传进来）和旧 module_switches，
## 返回本趟冻结的表：每键的配置值、有效值、原因与来源。规则层只读这张表。
class_name Mod05CampKeys
extends RefCounted

const VERSION := 1

const MARKET := "camp.market"
const SELL := "camp.sell"     # MOD-07 落实 acceptance#camp-map-progress 第 2 条：仓库卖出独立，默认沿用现状
const BARTER := "camp.barter"
const ALCHEMY := "camp.alchemy"
const SMITHY := "camp.smithy"
const FLETCHING := "camp.fletching"
const TECH_RESEARCH := "camp.tech_research"
const TECH_EFFECTS := "camp.tech_effects"
const TECH_EFFECTS_OFF := "camp.tech_effects_off"     # 单关某几项科技效果：科技 id 列表（等级不动）
const NURSERY := "camp.nursery"
const CANTEEN_COOK := "camp.canteen_cook"
const CANTEEN_EAT := "camp.canteen_eat"
const COMMISSIONS := "camp.commissions"

## 来源
const SRC_CFG := "cfg"
const SRC_LEGACY := "legacy"
const SRC_DEFAULT := "default"

## 原因
const WHY_ON := ""
const WHY_OFF := "off"                 # 配置关
const WHY_LEGACY_OFF := "legacy_off"   # 旧键关、新键未配置
const WHY_NEEDS := "needs:"            # 硬依赖关（后接依赖键）
const WHY_BAD := "bad_value"           # 配置值不是 bool：按未配置处理，记原因

## 键表。default 一律沿用原基线（开）；所有卡不改正式默认值。
## facility = GameFlow.facility_open 的设施 id（开启仍须满足原资格）；owner = 存档里归它管的字段。
const KEYS: Array[Dictionary] = [
	{"key": MARKET, "default": true, "deps": [], "service": "Market", "facility": "market",
		"owner": ["meta.market_stock", "meta.market_refreshes", "meta.funds(spend/earn)"],
		"inputs": "MarketRules, ItemDatabase, warehouse", "outputs": "funds, warehouse items"},
	{"key": SELL, "default": true, "deps": [], "service": "MetaState.sell_*", "facility": "",
		"owner": ["meta.warehouse(remove)", "meta.funds(earn)"], "inputs": "uid(s), sell_ratio", "outputs": "funds"},
	{"key": BARTER, "default": true, "deps": [MARKET], "service": "Market.refresh/restock", "facility": "market",
		"owner": ["meta.market_stock", "meta.market_refreshes"],
		"inputs": "MarketRules, BagPool, market rng", "outputs": "new stock"},
	{"key": ALCHEMY, "default": true, "deps": [], "service": "Alchemy", "facility": "alchemy",
		"owner": ["meta.dust", "meta.warehouse(remove)"], "inputs": "uids, sell_ratio", "outputs": "dust"},
	{"key": SMITHY, "default": true, "deps": [], "service": "Smithy/StandardCraft", "facility": "smithy",
		"owner": ["meta.warehouse", "meta.dust", "meta.funds"], "inputs": "recipe id, dust, picks", "outputs": "crafted item"},
	{"key": FLETCHING, "default": true, "deps": [], "service": "Fletching", "facility": "smithy",
		"owner": ["meta.funds", "item.charges"], "inputs": "uid, MarketRules(read-only price)", "outputs": "arrows"},
	{"key": TECH_RESEARCH, "default": true, "deps": [], "service": "TechService.submit/upgrade", "facility": "tech",
		"owner": ["meta.tech_levels", "meta.tech_deposits"], "inputs": "tech id, uid", "outputs": "tech level"},
	{"key": TECH_EFFECTS, "default": true, "deps": [], "service": "TechService.derive", "facility": "",
		"owner": ["(derived, not saved) tech_buffs/board_bonus/..."], "inputs": "tech_levels", "outputs": "derived effects"},
	{"key": NURSERY, "default": true, "deps": [], "service": "Nursery", "facility": "nursery",
		"owner": ["meta.nursery"], "inputs": "plot, crop, run_id", "outputs": "crops, harvest"},
	{"key": CANTEEN_COOK, "default": true, "deps": [], "service": "Canteen(pot/menus)", "facility": "canteen",
		"owner": ["meta.canteen.pot", "meta.canteen.menus", "meta.canteen.active"], "inputs": "cells, menu", "outputs": "pot plan"},
	{"key": CANTEEN_EAT, "default": true, "deps": [], "service": "GameFlow.begin meal + MealModule", "facility": "canteen",
		"owner": ["meta.canteen.pot", "meta.canteen.last", "meta.canteen.eaten"], "inputs": "pot, meal mode", "outputs": "meal into run"},
	{"key": COMMISSIONS, "default": true, "deps": [], "service": "Commissions/NoticeBoard", "facility": "",
		"owner": ["meta.commissions(taken/board/progress)", "NOT grants"], "inputs": "defs, run result", "outputs": "letters, progress, rewards"},
]

## 旧键（RunState module_switches，RunModules id）→ 新键。独立键已配置时以独立键为准。
## MOD-07 落实第 3 条：旧 meal、commission 只管局内，不再映射到营地吃饭与委托（表留空，读法保留）
const LEGACY: Dictionary = {}


static func keys() -> Array[String]:
	var out: Array[String] = []
	for row in KEYS:
		out.append(String(row["key"]))
	return out


static func row_of(key: String) -> Dictionary:
	for row in KEYS:
		if row["key"] == key:
			return row
	return {}


## 冻结本趟的开关表。[param cfg]：键 → bool（另可带 [constant TECH_EFFECTS_OFF] 列表）；
## [param legacy]：旧 module_switches（id → bool）。都不改动。
static func snapshot(cfg: Variant = {}, legacy: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	var l: Dictionary = legacy if legacy is Dictionary else {}
	var rows := {}
	for row in KEYS:
		var key: String = row["key"]
		var r := {"configured": null, "value": bool(row["default"]), "why": WHY_ON, "source": SRC_DEFAULT, "note": ""}
		if c.has(key):
			if c[key] is bool:
				r["configured"] = c[key]
				r["value"] = c[key]
				r["source"] = SRC_CFG
				r["why"] = WHY_ON if c[key] else WHY_OFF
			else:
				r["note"] = WHY_BAD
		if r["source"] == SRC_DEFAULT:
			for old in LEGACY:
				if LEGACY[old] == key and l.has(old) and l[old] is bool:
					r["value"] = l[old]
					r["source"] = SRC_LEGACY
					r["why"] = WHY_ON if l[old] else WHY_LEGACY_OFF
		rows[key] = r
	for row in KEYS:     # 硬依赖：依赖关了只停本项，报原因；不暗开依赖
		var r: Dictionary = rows[row["key"]]
		for dep in row["deps"]:
			if r["value"] and not rows[dep]["value"]:
				r["value"] = false
				r["why"] = WHY_NEEDS + String(dep)
	var off: Array[String] = []
	var raw_off: Variant = c.get(TECH_EFFECTS_OFF, [])
	if raw_off is Array:
		for id in raw_off:
			if (id is String or id is StringName) and String(id) != "" and not off.has(String(id)):
				off.append(String(id))
	off.sort()
	var unknown := {}
	for k in c:
		if not rows.has(String(k)) and String(k) != TECH_EFFECTS_OFF:
			unknown[String(k)] = c[k]
	return {"version": VERSION, "keys": rows, "tech_effects_off": off, "unknown": unknown}


static func on(snap: Dictionary, key: String) -> bool:
	var rows: Dictionary = snap.get("keys", {})
	if not rows.has(key):
		return true     # 未登记的键不归本卡管：沿用原基线
	return bool(rows[key]["value"])


static func why(snap: Dictionary, key: String) -> String:
	var rows: Dictionary = snap.get("keys", {})
	return String(rows[key]["why"]) if rows.has(key) else WHY_ON
