## MOD-257：元素之躯的免疫与异色增伤（只读）。
##
## 宿主次序（[DamageResolver]）：受伤前改完类型后，最终类型与属性相同、不是真实伤害 → 这一包取消（免疫，事件带 immune）；
## 属性集合（[constant EnemyDef.ELEMENT_BODIES]）里的另外几种 → 在易伤轴、按类型易伤之后再乘倍率，乘完才扣护甲；
## 物理、真实伤害和不在集合里的类型不吃。施印另算：同属性的状态印不上（[method CombatantRuntime.has_element_aura]），
## 与按 id 免疫的状态（[method CombatantRuntime.is_immune]）分开列。这里只读，不改伤害与反应。
class_name Mod257Body
extends RefCounted

const K := preload("res://core/run/mod_257/mod257_keys.gd")


## 一包伤害对元素之躯 [param body] 属于哪一类：immune / boosted / none
static func kind_of(body: StringName, type: StringName, pure: bool) -> String:
	if body == &"" or pure:
		return "none"
	if type == body:
		return "immune"
	if EnemyDef.ELEMENT_BODIES.has(type):
		return "boosted"
	return "none"


## 一个状态打在元素之躯上：aura_immune（同属性印不上）/ buff_immune（按 id 免疫）/ applies
static func mark_of(body: StringName, def: BuffDef, immune_ids: Array = []) -> String:
	if immune_ids.has(def.id):
		return "buff_immune"
	if body != &"" and def.element == body:
		return "aura_immune"
	return "applies"


## 宿主的倍率次序（打在身上的那几步），不含数值
static func order_of(body: StringName, type: StringName, pure: bool) -> Array:
	match kind_of(body, type, pure):
		"immune":
			return ["cancel"]
		"boosted":
			return ["block", "taken_axis", "taken_by_type", "element_body", "armor", "hp"]
	if pure:
		return ["hp"]
	return ["block", "taken_axis", "taken_by_type", "armor", "hp"]


## 读原版战报里打在 [param side] 身上的每包 damage 事件：[param body] / [param factor] 是这一方的元素之躯与倍率（定点）
static func read(res: BattleResult, side: int, body: StringName, factor: int, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var rows: Array = []
	var counts := {"immune": 0, "boosted": 0, "none": 0, "absorbed_all": 0, "mismatch": 0}
	for e in res.log:
		if e.name != BattleEvent.DAMAGE or e.side != side:
			continue
		var p := e.payload
		var type := StringName(String(p.get("type", "")))
		var pure := bool(p.get("pure", false))
		var kind := kind_of(body, type, pure)
		var immune := bool(p.get("immune", false))
		var cancelled := bool(p.get("cancelled", false))
		var absorbed := int(p.get("absorbed", 0))
		var lost := int(p.get("amount", 0))
		var outcome := "hit"
		if immune:
			outcome = "immune"
		elif cancelled:
			outcome = "cancelled"
		elif lost <= 0 and absorbed > 0:
			outcome = "absorbed_all"
		elif lost <= 0:
			outcome = "zero"
		var why := ""
		if (kind == "immune") != immune:
			why = "mismatch"
		var row := {
			"time": e.time, "type": String(type), "pure": pure, "kind": kind, "outcome": outcome,
			"cancelled": cancelled, "immune": immune, "armor_taken": absorbed, "hp_lost": lost,
			"factor": factor if kind == "boosted" else StatMath.ONE, "why": why,
		}
		rows.append(row)
		counts[kind] += 1
		if outcome == "absorbed_all":
			counts["absorbed_all"] += 1
		if why != "":
			counts["mismatch"] += 1
	out["rows"] = rows
	out["counts"] = counts
	return out
