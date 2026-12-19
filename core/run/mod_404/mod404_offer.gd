## MOD-404：献祭报价逐条独立计算。每条规则分开看委托物、标签任一命中（列命中的是哪些）、格子数下限、体积档、
## 显式属性，再算未取整值（2^max(0,稀有度) × 倍率 × 格子数）、逐条取整；整件给逐条取整合计与先合计再取整的差，
## 失败的条件不另计分。只核报价，不走神坛扣件或经验入账。
class_name Mod404Offer
extends RefCounted

const FLOORS := [1, 2, 5, 9, 13]


static func grade(cells: int) -> int:
	var g := 0
	for i in FLOORS.size():
		if cells >= int(FLOORS[i]):
			g = i
	return g


## 一条规则对一件：{checks, failed, matched, raw, rounded, host_match, host_value}
static func rule_row(rule: OfferingRule, def: ItemDef) -> Dictionary:
	var cells := def.shape.cell_count() if def != null and def.shape != null else 0
	var hit: Array = []
	if def != null:
		for t in rule.tags:
			if def.tags.has(t):
				hit.append(String(t))
	var checks := {
		"commission": def != null and def.tags.has(ItemDef.COMMISSION),
		"tags": rule.tags.is_empty() or not hit.is_empty(),
		"min_cells": rule.min_cells <= 0 or cells >= rule.min_cells,
		"exact_grade": rule.exact_grade < 0 or grade(cells) == rule.exact_grade,
		"has_stat": rule.has_stat == &"" or (def != null and def.combat != null and def.combat.base_stats.has(String(rule.has_stat))),
	}
	var failed: Array = []
	if def == null:
		failed.append("no_def")
	if bool(checks["commission"]):
		failed.append("commission")
	for k in ["tags", "min_cells", "exact_grade", "has_stat"]:
		if not bool(checks[k]):
			failed.append(k)
	var matched := failed.is_empty()
	var raw := 0.0
	if matched:
		raw = pow(2.0, float(maxi(0, def.rarity))) * rule.multiplier * (float(cells) if rule.per_cell else 1.0)
	return {"checks": checks, "hit": hit, "cells": cells, "grade": grade(cells), "failed": failed, "matched": matched,
		"raw": raw, "rounded": maxi(0, roundi(raw)) if matched else 0,
		"host_match": rule.matches(def), "host_value": rule.value(def)}


## 一位神对一件：逐条行、逐条取整合计、合并取整、赐福翻倍、原 offering_value
static func item(faith: FaithDef, def: ItemDef) -> Dictionary:
	var rows: Array = []
	var sum_rounded := 0
	var sum_raw := 0.0
	for r in faith.offerings:
		if r == null:
			continue
		var row := rule_row(r as OfferingRule, def)
		rows.append(row)
		sum_rounded += int(row["rounded"])
		sum_raw += float(row["raw"])
	var doubled := sum_rounded > 0 and def != null and def.is_blessed() and def.faith_tag() == faith.tag()
	var total := sum_rounded * (2 if doubled else 1)
	var merged := maxi(0, roundi(sum_raw)) * (2 if doubled else 1)
	return {"rows": rows, "matched": rows.filter(func(x): return bool(x["matched"])).size(), "sum_rounded": sum_rounded, "sum_raw": sum_raw,
		"merged": merged, "doubled": doubled, "total": total, "host": faith.offering_value(def), "round_gap": total - merged,
		"same": total == faith.offering_value(def) and rows.all(func(x): return bool(x["matched"]) == bool(x["host_match"]) and int(x["rounded"]) == int(x["host_value"]))}


## 全部神 × 全部物品：不一致的、多条命中的、逐条与合并取整有差的
static func scan(faiths: Array, items: ItemDatabase) -> Dictionary:
	var differ: Array = []
	var multi: Array = []
	var gaps: Array = []
	var pairs := 0
	var ids: Array = items.all_ids()
	ids.sort()
	for f in faiths:
		for id in ids:
			var def := items.get_def(id)
			var r := item(f as FaithDef, def)
			pairs += 1
			if not bool(r["same"]):
				differ.append({"faith": String((f as FaithDef).id), "item": String(id), "mine": r["total"], "host": r["host"]})
			if int(r["matched"]) >= 2:
				multi.append({"faith": String((f as FaithDef).id), "item": String(id), "n": r["matched"], "total": r["total"]})
			if int(r["round_gap"]) != 0:
				gaps.append({"faith": String((f as FaithDef).id), "item": String(id), "gap": r["round_gap"]})
	return {"pairs": pairs, "differ": differ, "multi": multi, "gaps": gaps}


static func look(faith: FaithDef, def: ItemDef, cfg: Variant = {}) -> Dictionary:
	var why := Mod404Config.from(cfg).why()
	if why != "":
		return {"why": why, "host": faith.offering_value(def)}
	var r := item(faith, def)
	r["why"] = ""
	return r
