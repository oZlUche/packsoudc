## MOD-410：胜率矩阵的反向变化提示与变体差值 —— 对 [method BalanceMatrix.markdown] 的输出离线核对。
## 从每格的胜 / 场（整数）独立复算：同一路同一段相邻档、同一路同一档相邻段的变化方向，超过 [constant BalanceMatrix.MONO_SLACK] 才算；
## 再把输出里的提示行和表五的变体差值解析出来逐条对。分开记：误报 / 漏报、浮点误差（整数算不该报、浮点算报了）、方向写反、跨缺格没比。
## 不重采战斗、不调平衡、不改 BalanceMatrix。
class_name Mod410MatrixCheck
extends RefCounted

## 两种相邻
const BY_TIER := "tier"         # 同段相邻档：档高了胜率反升
const BY_BRACKET := "bracket"   # 同档相邻段：段高了胜率反降
## 一条提示的归类
const HIT := "hit"              # 该报、报了
const MISS := "miss"            # 该报、没报
const FALSE := "false"          # 不该报、报了（整数也不支持）
const FLOAT := "float"          # 不该报、报了，只因浮点：整数算恰好不超过
const DIRECTION := "direction"  # 报了，但这一对实际是另一个方向


## 造一格（测试和工具用）
static func cell_of(wins: int, fights: int) -> Dictionary:
	return {"fights": fights, "wins": wins, "draws": 0, "rate": float(wins) / fights if fights > 0 else 0.0, "duration": 10.0,
		"hp_left": 0.5 if wins > 0 else 0.0}


## 造一张结果：[param scores] = {"流派/段": {档: [胜, 场]}}；缺的格子不放
static func build(archetypes: Array, brackets: Array, tiers: Array, scores: Dictionary, groups: Dictionary = {}) -> Dictionary:
	var cells := {}
	var steps := {}
	for k in brackets:
		steps[k] = [k, -1]
	for g in scores:
		var row := {}
		for t in scores[g]:
			row[int(t)] = cell_of(int(scores[g][t][0]), int(scores[g][t][1]))
		cells[g] = row
	var a_list: Array[String] = []
	for a in archetypes:
		a_list.append(String(a))
	var b_list: Array[int] = []
	for k in brackets:
		b_list.append(int(k))
	return {"archetypes": a_list, "brackets": b_list, "tiers": tiers, "steps": steps, "cells": cells, "assumptions": [], "groups": groups}


static func _cell(result: Dictionary, a: String, k: int, t: int) -> Dictionary:
	var row: Dictionary = (result["cells"] as Dictionary).get("%s/%d" % [a, k], {})
	return row.get(t, {})


## 两格之间：精确的百分点差（cur − prev，整数换算）、源头那样用浮点算的差、整数判超没超、浮点判超没超
static func pair(c0: Dictionary, c1: Dictionary, sign_: int) -> Dictionary:
	var w0 := int(c0["wins"])
	var f0 := int(c0["fights"])
	var w1 := int(c1["wins"])
	var f1 := int(c1["fights"])
	var num := 100 * (w1 * f0 - w0 * f1) * sign_     # 反向量 × f0 × f1
	var den := f0 * f1
	var exact := float(num) / den if den > 0 else 0.0
	var flt := (float(c1["rate"]) - float(c0["rate"])) * 100.0 * sign_
	return {"prev": float(c0["rate"]) * 100.0, "cur": float(c1["rate"]) * 100.0, "exact": exact, "float": flt,
		"exact_hit": den > 0 and float(num) > BalanceMatrix.MONO_SLACK * den, "float_hit": flt > BalanceMatrix.MONO_SLACK,
		"rate_ok": is_equal_approx(float(c0["rate"]), float(w0) / f0 if f0 > 0 else 0.0) and is_equal_approx(float(c1["rate"]), float(w1) / f1 if f1 > 0 else 0.0)}


## 全部相邻对：[{kind, a, fixed（段或档）, from, to, ...pair}]；另列跨缺格没比的 gaps（中间缺一格，两头隔着也反了）
static func pairs(result: Dictionary) -> Dictionary:
	var out: Array = []
	var gaps: Array = []
	var tiers: Array = result["tiers"]
	var brackets: Array = result["brackets"]
	for a in result["archetypes"]:
		for k in brackets:
			_walk(result, out, gaps, BY_TIER, String(a), int(k), tiers, func(x): return _cell(result, String(a), int(k), int(x)), 1)
		for t in tiers:
			_walk(result, out, gaps, BY_BRACKET, String(a), int(t), brackets, func(x): return _cell(result, String(a), int(x), int(t)), -1)
	return {"pairs": out, "gaps": gaps}


static func _walk(_result: Dictionary, out: Array, gaps: Array, kind: String, a: String, fixed: int, axis: Array, get_cell: Callable, sign_: int) -> void:
	var last_i := -1
	for i in axis.size():
		var c: Dictionary = get_cell.call(axis[i])
		if c.is_empty():
			continue
		if i > 0:
			var prev: Dictionary = get_cell.call(axis[i - 1])
			if not prev.is_empty():
				var p := pair(prev, c, sign_)
				p.merge({"kind": kind, "a": a, "fixed": fixed, "from": int(axis[i - 1]), "to": int(axis[i])})
				out.append(p)
			elif last_i >= 0:
				var p2 := pair(get_cell.call(axis[last_i]), c, sign_)
				p2.merge({"kind": kind, "a": a, "fixed": fixed, "from": int(axis[last_i]), "to": int(axis[i])})
				gaps.append(p2)
		last_i = i


## 输出里的提示行：[{kind, a, fixed, from, to, prev_shown, cur_shown, line}]
static func parse_alerts(md: String) -> Array:
	var out: Array = []
	var re_t := RegEx.new()
	re_t.compile("^- (.+) 段 (-?\\d+)：档 (-?\\d+) → 档 (-?\\d+) 胜率反升 (\\d+)% → (\\d+)%$")
	var re_b := RegEx.new()
	re_b.compile("^- (.+) 档 (-?\\d+)：段 (-?\\d+) → 段 (-?\\d+) 胜率反降 (\\d+)% → (\\d+)%$")
	for line in md.split("\n"):
		for pr in [[re_t, BY_TIER], [re_b, BY_BRACKET]]:
			var m: RegExMatch = (pr[0] as RegEx).search(line)
			if m != null:
				out.append({"kind": pr[1], "a": m.get_string(1), "fixed": int(m.get_string(2)), "from": int(m.get_string(3)), "to": int(m.get_string(4)),
					"prev_shown": int(m.get_string(5)), "cur_shown": int(m.get_string(6)), "line": line})
	return out


static func _key(x: Dictionary) -> String:
	return "%s|%s|%d|%d|%d" % [x["kind"], x["a"], x["fixed"], x["from"], x["to"]]


## 提示逐条对：{rows: [{key, verdict, …}], hits, misses, false_alarms, floats, directions, gaps（跨缺格两头也反了的）, shown_ok（提示里的两个百分比和复算一致）}
static func check_alerts(result: Dictionary, md: String) -> Dictionary:
	var ps := pairs(result)
	var by_key := {}
	for p in ps["pairs"]:
		by_key[_key(p)] = p
	var alerts := parse_alerts(md)
	var seen := {}
	var rows: Array = []
	var shown_ok := true
	for al in alerts:
		var k := _key(al)
		seen[k] = true
		var p: Dictionary = by_key.get(k, {})
		var verdict := FALSE
		if not p.is_empty():
			if bool(p["exact_hit"]):
				verdict = HIT
			elif float(p["exact"]) < 0.0:
				verdict = DIRECTION
			elif bool(p["float_hit"]):
				verdict = FLOAT
			if int(al["prev_shown"]) != int(roundf(float(p["prev"]))) or int(al["cur_shown"]) != int(roundf(float(p["cur"]))):
				shown_ok = false
		rows.append({"key": k, "verdict": verdict, "alert": al, "pair": p})
	for p in ps["pairs"]:
		if bool(p["exact_hit"]) and not seen.has(_key(p)):
			rows.append({"key": _key(p), "verdict": MISS, "alert": {}, "pair": p})
	var count := func(v: String) -> int: return rows.filter(func(r): return r["verdict"] == v).size()
	return {"rows": rows, "hits": count.call(HIT), "misses": count.call(MISS), "false_alarms": count.call(FALSE), "floats": count.call(FLOAT),
		"directions": count.call(DIRECTION), "gaps": (ps["gaps"] as Array).filter(func(g): return bool(g["exact_hit"])), "shown_ok": shown_ok,
		"all_pairs": (ps["pairs"] as Array).size()}


## 表五逐格：{rows: [{a, base, bracket, tier, shown, exact（百分点，整数换算）, want（照 %+.0f 印精确值）, verdict: ok|display|missing_base|wrong}], ...}
## display = 印出来的和精确值四舍五入后不同、但只差浮点舍入（|shown − exact| ≤ 0.5 + 1e-9）
static func check_variants(result: Dictionary, md: String) -> Dictionary:
	var groups: Dictionary = result.get("groups", {})
	var shown := _variant_table(md, result["tiers"])
	var rows: Array = []
	for k in result["brackets"]:
		for a in result["archetypes"]:
			var base := String(groups.get(a, ""))
			if base == "" or base == a:
				continue
			var line: Array = shown.get("%d|%s" % [k, a], [])
			for i in (result["tiers"] as Array).size():
				var t := int(result["tiers"][i])
				var c := _cell(result, String(a), int(k), t)
				var c0 := _cell(result, base, int(k), t)
				var got := String(line[i]) if i < line.size() else "(缺行)"
				var row := {"a": a, "base": base, "bracket": k, "tier": t, "shown": got, "exact": null, "want": "—", "verdict": "ok"}
				if c.is_empty() or c0.is_empty():
					row["verdict"] = "missing_base" if c0.is_empty() and got == "—" else ("ok" if got == "—" else "wrong")
				else:
					var ex := float(100 * (int(c["wins"]) * int(c0["fights"]) - int(c0["wins"]) * int(c["fights"]))) / (int(c["fights"]) * int(c0["fights"]))
					row["exact"] = ex
					row["want"] = "%+.0f" % ex
					if got != row["want"]:
						row["verdict"] = "display" if got.is_valid_float() and absf(float(got) - ex) <= 0.5 + 1e-9 else "wrong"
				rows.append(row)
	var count := func(v: String) -> int: return rows.filter(func(r): return r["verdict"] == v).size()
	return {"rows": rows, "ok": count.call("ok"), "display": count.call("display"), "missing_base": count.call("missing_base"), "wrong": count.call("wrong"),
		"table": not shown.is_empty()}


## 表五解析：{"段|变体": [每档那一格的文字]}
static func _variant_table(md: String, _tiers: Array) -> Dictionary:
	var out := {}
	var on := false
	for line in md.split("\n"):
		if line.begins_with("## "):
			on = line.begins_with("## 五 兵刃变体")
			continue
		if not on or not line.begins_with("| ") or line.begins_with("| 段") or line.begins_with("|---"):
			continue
		var parts := line.split("|")
		if parts.size() < 4:
			continue
		var k := int(parts[1].strip_edges().get_slice("（", 0))
		var a := parts[2].strip_edges()
		var vals: Array = []
		for i in range(3, parts.size() - 1):
			vals.append(parts[i].strip_edges())
		out["%d|%s" % [k, a]] = vals
	return out
