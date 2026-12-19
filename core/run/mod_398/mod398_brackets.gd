## MOD-398：校准分段表（AssumptionStats.table / bracket_table）从逐场清单到报表的转换，独立重建后逐格对照。
## 段号、分组、每格有效数、中位数与上下四分位都自己算；缺项不补零，测得零照算。只用自造清单，不重采战斗、不写权重。
class_name Mod398Brackets
extends RefCounted

## 难度 id → 段位门槛（不给就按原 BalanceMatrix.brackets_of 读，读不到用它的缺省）
static func thresholds(diff: String, given: Dictionary = {}) -> Array:
	if given.has(diff):
		return (given[diff] as Array).duplicate()
	return Array(BalanceMatrix.brackets_of(diff))


## 一行的段：{own, steps, label（报表上的段号）, index（猎手段位下标）, threshold, source, conflict}
## 自带段号的（木桩）原样用；没带的按步数取不超过步数的最大门槛（报表写的是门槛值，不是下标）
static func bracket(row: Dictionary, given: Dictionary = {}) -> Dictionary:
	var th := thresholds(String(row.get("difficulty", "")), given)
	var steps := int(row.get("steps", 0))
	var idx := 0
	var thr := 0
	for i in th.size():
		if steps >= int(th[i]):
			idx = i
			thr = maxi(thr, int(th[i]))
	var out := {"steps": steps, "index": idx, "threshold": thr, "own": null, "source": "steps", "label": thr, "conflict": false}
	if row.has("bracket"):
		out["own"] = int(row["bracket"])
		out["source"] = "own"
		out["label"] = int(row["bracket"])
		out["conflict"] = row.has("steps") and int(row["bracket"]) != idx
	return out


## 线性插值分位（自己写：排序后在 (n-1)·q 处插值）
static func q_of(list: Array, q: float) -> float:
	if list.is_empty():
		return NAN
	var v := list.duplicate()
	v.sort()
	var h := (v.size() - 1) * clampf(q, 0.0, 1.0)
	var lo := int(floor(h))
	var hi := mini(lo + 1, v.size() - 1)
	return float(v[lo]) + (h - float(lo)) * (float(v[hi]) - float(v[lo]))


## 一列量到的值：有键才算（缺项不补零），值是数才算
static func vals(rows: Array, key: String) -> Dictionary:
	var got: Array = []
	var missing := 0
	var zero := 0
	var not_num := 0
	for r in rows:
		if not (r is Dictionary):
			continue
		if not (r as Dictionary).has(key):
			missing += 1
			continue
		var v: Variant = r[key]
		if not (v is int or v is float):
			not_num += 1
			continue
		if float(v) == 0.0:
			zero += 1
		got.append(float(v))
	return {"values": got, "n": got.size(), "missing": missing, "zero": zero, "not_num": not_num}


static func cell(rows: Array, key: String) -> Dictionary:
	var v := vals(rows, key)
	var a: Array = v["values"]
	v["median"] = q_of(a, 0.5)
	v["q25"] = q_of(a, 0.25)
	v["q75"] = q_of(a, 0.75)
	return v


## 按段分组：{label → [行]}，段号按原规则（自带优先、否则门槛值）
static func groups(rows: Array, given: Dictionary = {}) -> Dictionary:
	var out := {}
	for r in rows:
		if not (r is Dictionary):
			continue
		var b := bracket(r, given)
		(out.get_or_add(int(b["label"]), []) as Array).append(r)
	return out


static func fmt(v: float) -> String:
	return "—" if is_nan(v) else "%.2f" % v


## 独立出段位表：{labels, heads: {label → 场数}, cells: {key → {label → cell}}}
static func rebuild(rows: Array, keys: Array = AssumptionStats.BRACKET_KEYS, given: Dictionary = {}) -> Dictionary:
	var g := groups(rows, given)
	var labels: Array = g.keys()
	labels.sort()
	var heads := {}
	var cells := {}
	for b in labels:
		heads[b] = (g[b] as Array).size()
	for k in keys:
		cells[k] = {}
		for b in labels:
			cells[k][b] = cell(g[b], String(k))
	return {"labels": labels, "heads": heads, "cells": cells}


## 把原 bracket_table 的文字表读回来：{labels, heads, cells: {key → {label → {median_text, n}}}}
static func parse_host(lines: Array) -> Dictionary:
	var out := {"labels": [], "heads": {}, "cells": {}}
	if lines.is_empty():
		return out
	var head := String(lines[0])
	var re := RegEx.create_from_string("段 (-?\\d+)（(\\d+) 场）")
	for m in re.search_all(head):
		var b := int(m.get_string(1))
		out["labels"].append(b)
		out["heads"][b] = int(m.get_string(2))
	var cre := RegEx.create_from_string("^\\s*(\\S+)（(\\d+)）\\s*$")
	for i in range(2, lines.size()):
		var parts := String(lines[i]).split("|")
		if parts.size() < 3:
			continue
		var key := parts[1].strip_edges().trim_prefix("`").trim_suffix("`")
		out["cells"][key] = {}
		for j in (out["labels"] as Array).size():
			var txt := parts[j + 2].strip_edges() if j + 2 < parts.size() else ""
			var m := cre.search(txt)
			out["cells"][key][out["labels"][j]] = {"median_text": m.get_string(1) if m != null else txt, "n": int(m.get_string(2)) if m != null else 0, "raw": txt}
	return out


## 逐格对照：段头场数、格内有效数、中位数文字；无值占位
static func compare(rows: Array, given: Dictionary = {}) -> Dictionary:
	var mine := rebuild(rows, AssumptionStats.BRACKET_KEYS, given)
	var host := parse_host(Array(AssumptionStats.bracket_table(rows)))
	var diffs: Array = []
	if mine["labels"] != host["labels"]:
		diffs.append({"at": "labels", "mine": mine["labels"], "host": host["labels"]})
	for b in mine["labels"]:
		if int(mine["heads"][b]) != int(host["heads"].get(b, -1)):
			diffs.append({"at": "head %d" % b, "mine": mine["heads"][b], "host": host["heads"].get(b)})
	for k in AssumptionStats.BRACKET_KEYS:
		for b in mine["labels"]:
			var c: Dictionary = mine["cells"][k][b]
			var h: Dictionary = (host["cells"].get(k, {}) as Dictionary).get(b, {})
			var want_text := "—" if int(c["n"]) == 0 else fmt(float(c["median"]))
			var host_text := String(h.get("median_text", "?"))
			var host_n := int(h.get("n", 0))
			if want_text != host_text or int(c["n"]) != host_n:
				diffs.append({"at": "%s 段 %d" % [k, b], "mine": "%s（%d）" % [want_text, int(c["n"])], "host": String(h.get("raw", "?"))})
	return {"mine": mine, "host": host, "diffs": diffs, "same": diffs.is_empty()}


## 主表对照（不分段）：每个系数的中位数、四分位、场数
static func compare_main(rows: Array) -> Dictionary:
	var lines := AssumptionStats.table(rows, null)
	var diffs: Array = []
	var by := {}
	for i in range(2, lines.size()):
		var parts := String(lines[i]).split("|")
		if parts.size() < 6:
			continue
		by[parts[1].strip_edges().trim_prefix("`").trim_suffix("`")] = parts
	for k in AssumptionStats.KEYS:
		var c := cell(rows, k)
		var p: PackedStringArray = by.get(k, PackedStringArray())
		var want_med := "—" if int(c["n"]) == 0 else fmt(float(c["median"]))
		var want_q := "—" if int(c["n"]) == 0 else "%s ～ %s" % [fmt(float(c["q25"])), fmt(float(c["q75"]))]
		var got := [p[3].strip_edges(), p[4].strip_edges(), int(p[5].strip_edges())] if p.size() >= 6 else ["?", "?", -1]
		if [want_med, want_q, int(c["n"])] != got:
			diffs.append({"key": k, "mine": [want_med, want_q, int(c["n"])], "host": got})
	return {"diffs": diffs, "same": diffs.is_empty(), "lines": lines}


## 段号两种口径：报表（门槛值）与猎手段位（下标）
static func scales(rows: Array, given: Dictionary = {}) -> Array:
	var out: Array = []
	for r in rows:
		if r is Dictionary:
			var b := bracket(r, given)
			out.append({"difficulty": String(r.get("difficulty", "")), "steps": b["steps"], "own": b["own"], "label": b["label"], "index": b["index"],
				"hunter": HunterMechanic.bracket_of_steps(Array(thresholds(String(r.get("difficulty", "")), given), TYPE_INT, "", null), int(b["steps"])),
				"conflict": b["conflict"]})
	return out


static func look(rows: Array, cfg: Variant = {}) -> Dictionary:
	var why := Mod398Config.from(cfg).why()
	if why != "":
		return {"why": why, "lines": AssumptionStats.bracket_table(rows)}
	var r := compare(rows)
	r["why"] = ""
	r["main"] = compare_main(rows)
	return r
