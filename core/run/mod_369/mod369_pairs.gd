## MOD-369：难度候选表的逐场配对和分组归属。从 DifficultyCandidates.compare 的两份明细（基线、改后）独立核每个 case_id
## 的对应：有效配对、改后重复覆盖、基线重复（后一条顶掉前一条）、缺基线、缺改后、档位漂移（两侧段 / 档不同）、流派漂移；
## 再按两种分组（段 / 档；段 / 档 / 流派）独立算样本数、可配对数、胜率差与时长差，与原 compare 逐格对照，给首个无法一一配对的行。
## 只核逐场资格，不重做抽样算法（区间仍由原自助法给，这里只核点估计与对数）。
class_name Mod369Pairs
extends RefCounted

const K := preload("res://core/run/mod_369/mod369_keys.gd")
const D := preload("res://core/run/calibration/difficulty_candidates.gd")


static func _won(row: Dictionary) -> Variant:
	if not row.get("valid", false):
		return null
	return 1.0 if row.get("outcome", "") == BattleMetrics.WIN else 0.0


static func _dur(row: Dictionary) -> Variant:
	return row.get("duration") if row.get("valid", false) else null


## 逐场资格。返回 {rows: [{i, case_id, status, base_at, notes}], base_dups, missing_var, first_bad}
## status = paired / drift（段或档不同，原实现照改后归格）/ dup_var（同一 case_id 在改后第二次及以后出现，原实现照算）/ no_base（原实现跳过）
static func match(base_cases: Array, var_cases: Array) -> Dictionary:
	var base_at := {}
	var base_dups: Array = []
	for i in base_cases.size():
		var id := String((base_cases[i] as Dictionary)["case_id"])
		if base_at.has(id):
			base_dups.append({"case_id": id, "kept": i, "dropped": base_at[id]})
		base_at[id] = i
	var seen := {}
	var rows: Array = []
	var first_bad: Variant = null
	for i in var_cases.size():
		var r := var_cases[i] as Dictionary
		var id := String(r["case_id"])
		var row := {"i": i, "case_id": id, "status": "paired", "base_at": base_at.get(id, -1), "notes": []}
		if not base_at.has(id):
			row["status"] = "no_base"
		else:
			var b := base_cases[int(base_at[id])] as Dictionary
			if seen.has(id):
				row["status"] = "dup_var"
			elif int(b.get("bracket", -1)) != int(r.get("bracket", -1)) or int(b.get("tier", -1)) != int(r.get("tier", -1)):
				row["status"] = "drift"
			if String(b.get("archetype", "")) != String(r.get("archetype", "")):
				(row["notes"] as Array).append("arch_drift")
			if _won(r) == null or _won(b) == null:
				(row["notes"] as Array).append("invalid_side")
		seen[id] = int(seen.get(id, 0)) + 1
		if first_bad == null and (row["status"] != "paired" or (row["notes"] as Array).has("arch_drift")):
			first_bad = {"side": "var", "i": i, "case_id": id, "why": row["status"] if row["status"] != "paired" else "arch_drift"}
		rows.append(row)
	var missing_var: Array = []
	for id in base_at:
		if not seen.has(id):
			missing_var.append(id)
	if first_bad == null and not base_dups.is_empty():
		first_bad = {"side": "base", "i": base_dups[0]["kept"], "case_id": base_dups[0]["case_id"], "why": "dup_base"}
	if first_bad == null and not missing_var.is_empty():
		first_bad = {"side": "base", "i": base_at[missing_var[0]], "case_id": missing_var[0], "why": "no_var"}
	var counts := {}
	for r in rows:
		counts[r["status"]] = int(counts.get(r["status"], 0)) + 1
	return {"rows": rows, "base_dups": base_dups, "missing_var": missing_var, "first_bad": first_bad, "counts": counts}


static func _mean(a: Array) -> Variant:
	var t := 0.0
	var n := 0
	for v in a:
		if v == null:
			continue
		t += float(v)
		n += 1
	if n == 0:
		return null
	return t / n


## 独立分格：与原 compare 同口径（改后行的段 / 档 / 流派归格，没有基线的跳过）。每格 {key, bracket, tier, archetype, n, pairs_win, pairs_dur,
## base_win, win, win_diff, dur_diff, statuses}；另给只算 paired 一一对应（去掉重复覆盖与漂移）的同名量 strict_*
static func cells(base_cases: Array, var_cases: Array, by_archetype: bool) -> Array:
	var m := match(base_cases, var_cases)
	var acc := {}
	var order: Array = []
	for row in m["rows"]:
		if row["status"] == "no_base":
			continue
		var r := var_cases[int(row["i"])] as Dictionary
		var b := base_cases[int(row["base_at"])] as Dictionary
		var arch := String(r.get("archetype", "")) if by_archetype else ""
		var key := "%d/%d/%s" % [int(r["bracket"]), int(r["tier"]), arch]
		if not acc.has(key):
			acc[key] = {"key": key, "bracket": int(r["bracket"]), "tier": int(r["tier"]), "archetype": arch, "n": 0, "statuses": {},
				"bw": [], "vw": [], "wd": [], "dd": [], "s_wd": [], "s_dd": [], "s_n": 0}
			order.append(key)
		var a: Dictionary = acc[key]
		a["n"] = int(a["n"]) + 1
		a["statuses"][row["status"]] = int(a["statuses"].get(row["status"], 0)) + 1
		var wv: Variant = _won(r)
		var wb: Variant = _won(b)
		(a["bw"] as Array).append(wb)
		(a["vw"] as Array).append(wv)
		var wdiff: Variant = null
		if wv != null and wb != null:
			wdiff = float(wv) - float(wb)
		var dv: Variant = _dur(r)
		var db: Variant = _dur(b)
		var ddiff: Variant = null
		if dv != null and db != null:
			ddiff = float(dv) - float(db)
		(a["wd"] as Array).append(wdiff)
		(a["dd"] as Array).append(ddiff)
		if row["status"] == "paired":
			a["s_n"] = int(a["s_n"]) + 1
			(a["s_wd"] as Array).append(wdiff)
			(a["s_dd"] as Array).append(ddiff)
	var out: Array = []
	for k in order:
		var a: Dictionary = acc[k]
		out.append({
			"key": k, "bracket": a["bracket"], "tier": a["tier"], "archetype": a["archetype"], "n": a["n"], "statuses": a["statuses"],
			"pairs_win": (a["wd"] as Array).filter(func(v: Variant) -> bool: return v != null).size(),
			"pairs_dur": (a["dd"] as Array).filter(func(v: Variant) -> bool: return v != null).size(),
			"base_win": _mean(a["bw"]), "win": _mean(a["vw"]), "win_diff": _mean(a["wd"]), "dur_diff": _mean(a["dd"]),
			"strict_n": a["s_n"], "strict_win_diff": _mean(a["s_wd"]), "strict_dur_diff": _mean(a["s_dd"]),
		})
	return out


static func _close(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	return absf(float(a) - float(b)) < 1e-9


## 与原 compare 逐格对照：按 段/档/流派 定位，比 n、两侧胜率、胜率差与时长差的点估计与对数；另给原表的格顺序与按 (段, 档) 数字排的顺序
static func check(base_cases: Array, var_cases: Array, by_archetype: bool = false, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var mine := cells(base_cases, var_cases, by_archetype)
	var orig := D.compare(base_cases, var_cases, by_archetype)
	var by := {}
	for c in mine:
		by[c["key"]] = c
	var diffs: Array = []
	var orig_keys: Array = []
	for o in orig:
		var k := "%d/%d/%s" % [int(o["bracket"]), int(o["tier"]), String(o["archetype"])]
		orig_keys.append(k)
		if not by.has(k):
			diffs.append({"key": k, "field": "(cell)"})
			continue
		var c: Dictionary = by[k]
		var checks := {
			"n": int(o["n"]) == int(c["n"]), "base_win": _close(o["base_win"], c["base_win"]), "win": _close(o["win"], c["win"]),
			"win_diff": _close(o["win_diff"]["diff"], c["win_diff"]), "win_pairs": int(o["win_diff"]["n"]) == int(c["pairs_win"]),
			"dur_diff": _close(o["dur_diff"]["diff"], c["dur_diff"]), "dur_pairs": int(o["dur_diff"]["n"]) == int(c["pairs_dur"]),
		}
		for f in checks:
			if not checks[f]:
				diffs.append({"key": k, "field": f})
	var numeric := orig_keys.duplicate()
	numeric.sort_custom(func(x: String, y: String) -> bool:
		var bx := x.get_slice("/", 0).to_int()
		var by_ := y.get_slice("/", 0).to_int()
		if bx != by_:
			return bx < by_
		var tx := x.get_slice("/", 1).to_int()
		var ty := y.get_slice("/", 1).to_int()
		return tx < ty if tx != ty else x.get_slice("/", 2) < y.get_slice("/", 2))
	return {"on": true, "match": match(base_cases, var_cases), "cells": mine, "orig": orig, "diffs": diffs, "same": diffs.is_empty() and orig.size() == mine.size(),
		"order": orig_keys, "order_numeric": numeric, "order_same": orig_keys == numeric}
