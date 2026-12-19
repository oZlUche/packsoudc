## MOD-384：整锅属性抽样（原 CanteenAudit.fill / lines / samples + Canteen.meal_of）逐步还原。
## 每锅留摆位与逐件属性；独立复算整锅合计；对比「6×6 选出的优胜食材回填 4×4 / 5×5」与「每种尺寸各自选优」，选料差与公式差分列。
## 纯计算：不换正式配方，不调增益，不碰存档。
class_name Mod384Meal
extends RefCounted

const LINES := ["flat", "pct"]


## 一锅的摆位：每件 uid / id / 原点 / 朝向 / 占格；空格数；有没有还能塞进去的空位（独立逐格逐朝向试）
static func layout(pot_items: Array, side: int, probe: ItemDef = null) -> Dictionary:
	var used := {}
	var rows: Array = []
	var overlap := false
	var outside := false
	for x in pot_items:
		var it := x as ItemInstance
		var cells: Array = []
		for c in it.def.cells_rotated(it.rotation):
			var p: Vector2i = it.origin + c
			cells.append(p)
			if p.x < 0 or p.y < 0 or p.x >= side or p.y >= side:
				outside = true
			if used.has(p):
				overlap = true
			used[p] = it.uid
		rows.append({"uid": it.uid, "id": String(it.def.id), "origin": it.origin, "rot": it.rotation, "cells": cells})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var holes := side * side - used.size()
	var room := false
	if probe != null and probe.shape != null:
		for y in side:
			for x in side:
				for rot in 4:
					var ok := true
					for c in probe.cells_rotated(rot):
						var p: Vector2i = Vector2i(x, y) + c
						if p.x < 0 or p.y < 0 or p.x >= side or p.y >= side or used.has(p):
							ok = false
							break
					room = room or ok
	return {"rows": rows, "holes": holes, "overlap": overlap, "outside": outside, "room_left": room}


## 独立整锅合计：逐件查表（赐福版照本体 ×1.5），按类别归属性；固定 / 百分比各自累加、各自夹上限；饱腹累加（负的算 0）
static func my_meal(pot_items: Array, rules: CanteenRules) -> Dictionary:
	var flat := {}
	var pct := {}
	var units := {}
	var satiety := 0
	var rows: Array = []
	for x in pot_items:
		var it := x as ItemInstance
		if it == null or not Canteen.is_ingredient(it.def):
			continue
		var e := Canteen.table_entry(it.def, rules)
		var stat: StringName = Canteen.STAT_OF.get(StringName(String(e.get("category", ""))), &"")
		if OrganTraits.is_organ(it.def):
			satiety += maxi(0, int(e.get("satiety", 0)))
			rows.append({"uid": it.uid, "id": String(it.def.id), "organ": true})
			continue
		if stat == &"":
			continue
		satiety += maxi(0, int(e.get("satiety", 0)))
		var line := "flat" if e.has("flat") else ("pct" if e.has("pct") else "")
		var v := float(e.get(line, 0.0)) if line != "" else 0.0
		var key := "%s:%s" % [stat, line]
		units[key] = int(units.get(key, 0)) + 1
		if line == "flat":
			flat[String(stat)] = float(flat.get(String(stat), 0.0)) + v
		elif line == "pct":
			pct[String(stat)] = float(pct.get(String(stat), 0.0)) + v
		rows.append({"uid": it.uid, "id": String(it.def.id), "stat": String(stat), "line": line, "value": v, "satiety": int(e.get("satiety", 0))})
	for k in flat:
		flat[k] = clampf(float(flat[k]), 0.0, Canteen.CAP_FLAT)
	for k in pct:
		pct[k] = clampf(float(pct[k]), 0.0, Canteen.CAP_PCT)
	return {"flat": flat, "pct": pct, "satiety": satiety, "units": units, "rows": rows}


## 原 meal_of 与独立合计是否一致（同一份浮点累加顺序，逐项相等）
static func meal_same(a: Dictionary, b: Dictionary) -> bool:
	return a["flat"] == b["flat"] and a["pct"] == b["pct"] and int(a["satiety"]) == int(b["satiety"])


## 一件整锅放：每种边长的摆位、份数、合计；公式值 = 份数 × 单价（不夹上限、不累加浮点）与实际的差
static func single(def: ItemDef, items: ItemDatabase, rules: CanteenRules, first: Array[StringName]) -> Dictionary:
	var e := Canteen.entry_of(def, rules)
	var out := {"id": String(def.id), "entry": e, "sides": {}}
	for side in CanteenAudit.SIDES:
		var pot := CanteenAudit.fill(def, side, items, first)
		var host := Canteen.meal_of(pot, rules)
		var mine := my_meal(pot, rules)
		var n := int((host["ids"] as Dictionary).get(String(def.id), 0))
		var lay := layout(pot, side, def)
		var line := "flat" if e.has("flat") else "pct"
		var got := float((host[line] as Dictionary).get(String(e.get("stat", "")), 0.0))
		var formula := float(n) * float(e.get(line, 0.0))
		out["sides"][side] = {"count": n, "value": got, "formula": formula, "formula_gap": got - formula, "satiety": int(host["satiety"]),
			"same": meal_same(host, mine), "layout": lay, "shown": snappedf(got, 0.01)}
	return out


## 每条属性每条线：原 lines（按 6×6 选优、小锅回填）对每种边长各自选优；并列全部列出
static func compare_lines(items: ItemDatabase, rules: CanteenRules) -> Array:
	var host := CanteenAudit.lines(items, rules)
	var host_by := {}
	for row in host:
		host_by["%s:%s" % [row["stat"], row["line"]]] = row
	var out: Array = []
	var ids: Array = rules.entries.keys()
	for stat in Canteen.STATS:
		for line in LINES:
			var key := "%s:%s" % [stat, line]
			var first: Array[StringName] = []
			if stat != Canteen.CARRY:
				first = CanteenAudit.BASE_STAPLES
			var cand: Array = []
			for id in ids:
				var def := items.get_def(StringName(String(id)))
				var e := Canteen.entry_of(def, rules)
				if e.is_empty() or StringName(e["stat"]) != stat or not e.has(line):
					continue
				cand.append(single(def, items, rules, first))
			var row := {"key": key, "candidates": cand.size(), "host": host_by.get(key, {}), "sides": {}}
			for side in CanteenAudit.SIDES:
				var best := -INF
				var tied: Array = []
				for c in cand:
					var v := float(c["sides"][side]["value"])
					if v > best:
						best = v
						tied = [c["id"]]
					elif v == best:
						tied.append(c["id"])
				var h: Dictionary = row["host"]
				var hv := float(h["value"][side]) if not h.is_empty() else 0.0
				row["sides"][side] = {"own_best": tied, "own_value": best if not tied.is_empty() else 0.0, "host_id": String(h.get("id", "")),
					"host_value": hv, "pick_gap": (best - hv) if not tied.is_empty() else 0.0}
			var tied6: Array = row["sides"][6]["own_best"]
			row["host_in_tie6"] = row["host"].is_empty() or tied6.has(String(row["host"]["id"]))
			row["host_first_of_tie6"] = row["host"].is_empty() or tied6.is_empty() or String(row["host"]["id"]) == String(tied6[0])
			out.append(row)
	return out


## 抽样还原：同种子照原 samples 的抽法一锅锅重放，留每锅摆位与合计；每条线最高那锅与原结果比
static func replay_samples(items: ItemDatabase, side: int, n: int, seed_: int, rules: CanteenRules) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ids: Array = rules.entries.keys()
	ids.sort()
	var pots: Array = []
	var top := {}
	for k in n:
		var pot := GridInventory.new(Vector2i(side, side), 0, false)
		var misses := 0
		var uid := 1
		var draws: Array = []
		while misses < 6:
			var id := String(ids[rng.randi_range(0, ids.size() - 1)])
			var def := items.get_def(StringName(id))
			var inst := ItemInstance.create_preview(def, 0, uid)
			inst.uid = uid
			uid += 1
			var ok := pot.try_add(inst, true)
			draws.append([id, ok])
			if not ok:
				misses += 1
		var meal := my_meal(pot.items(), rules)
		pots.append({"n": k, "draws": draws, "layout": layout(pot.items(), side), "meal": meal})
		for stat in Canteen.STATS:
			for line in LINES:
				var key := "%s:%s" % [stat, line]
				var v := float((meal[line] as Dictionary).get(String(stat), 0.0))
				if not top.has(key) or v > float(top[key]["value"]):
					top[key] = {"value": v, "pot": k}
	var host := CanteenAudit.samples(items, side, n, seed_, rules)
	var diff: Array = []
	for key in host:
		if not top.has(key) or float(top[key]["value"]) != float(host[key]["value"]):
			diff.append(key)
	for key in top:
		if not host.has(key):
			diff.append(key)
	return {"pots": pots, "top": top, "host": host, "diff": diff}


static func look(items: ItemDatabase, rules: CanteenRules, cfg: Variant = {}) -> Dictionary:
	var why := Mod384Config.from(cfg).why()
	if why != "":
		return {"why": why, "lines": CanteenAudit.lines(items, rules).size()}
	return {"why": "", "lines": compare_lines(items, rules)}
