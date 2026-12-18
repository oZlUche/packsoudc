## MOD-360：实验明细与两种汇总报告的一致性。从同一份汇总独立还原每格应有的表格各栏与报告各栏，
## 回读 BalanceReport.csv 与 markdown 的输出（自带引号与分隔号的 CSV 解析、报告「每格」表拆栏），按格与栏名定位首个不同字段；
## 另把两种输出互相对照（有效、请求、平、超时、胜率换成百分数后）。只读原报告，不重算对战。
class_name Mod360Agree
extends RefCounted

const K := preload("res://core/run/mod_360/mod360_keys.gd")
const R := preload("res://core/run/calibration/balance_report.gd")

const MD_COLS: Array[String] = ["cell", "valid_of", "win", "ci", "draw", "timeout", "dur", "hp_win", "foe_hp_loss", "no_hit", "min_hp"]


## 格的排列：原报告按格名字符串排序。另给按「段 / 档」数字排的顺序，两者不同就单列
static func order_of(summary: Dictionary) -> Dictionary:
	var keys: Array = (summary.get("cells", {}) as Dictionary).keys()
	var text := keys.duplicate()
	text.sort()
	var num := keys.duplicate()
	num.sort_custom(func(a: String, b: String) -> bool:
		var ka := _num_key(a)
		var kb := _num_key(b)
		for i in mini(ka.size(), kb.size()):
			if ka[i] != kb[i]:
				return str(ka[i]) < str(kb[i]) if (ka[i] is String or kb[i] is String) else int(ka[i]) < int(kb[i])
		return ka.size() < kb.size())
	return {"text": text, "numeric": num, "same": text == num}


static func _num_key(c: String) -> Array:
	var out: Array = []
	for part in c.split("/"):
		var p := String(part)
		var digits := p.trim_prefix("t")
		if digits.is_valid_int():
			out.append(int(digits))
		else:
			out.append(p)
	return out


## 一格的事实：有效场次、胜场、胜率状态（no_valid = 没有有效场，胜率空；no_win = 有效但 0 胜；ok）与缺测栏
static func facts_of(s: Dictionary) -> Dictionary:
	var oc: Dictionary = s.get("outcomes", {})
	var wr: Variant = s.get("win_rate")
	var state := "ok"
	if wr == null:
		state = "no_valid"
	elif int(oc.get(BattleMetrics.WIN, 0)) == 0:
		state = "no_win"
	var missing: Array[String] = []
	var probe := {
		"dur_p50": _dig(s, ["duration", "all", "p50"]),
		"hp_win_p50": _dig(s, ["hp_end", 0, BattleMetrics.WIN, "p50"]),
		"foe_hp_loss_p50": _dig(s, ["hp_end", 1, BattleMetrics.LOSS, "p50"]),
		"no_hit_rate": _dig(s, ["no_hit", 0, "p"]),
		"min_hp_p50": _dig(s, ["min_hp", 0, "p50"]),
		"low_hp_time_p50": _dig(s, ["low_hp_time", 0, "p50"]),
		"first_damage_p50": _dig(s, ["first_damage", 0, "p50"]),
	}
	for k in probe:
		if probe[k] == null:
			missing.append(k)
	return {"valid": int(s.get("valid", 0)), "requested": int(s.get("requested", 0)), "wins": int(oc.get(BattleMetrics.WIN, 0)), "state": state, "missing": missing}


static func _dig(v: Variant, path: Array) -> Variant:
	var cur: Variant = v
	for k in path:
		if cur is Dictionary and (cur as Dictionary).has(k):
			cur = (cur as Dictionary)[k]
		elif cur is Array and k is int and int(k) < (cur as Array).size():
			cur = (cur as Array)[k]
		else:
			return null
	return cur


## 独立还原的 CSV 一格（未加引号的原值）：数值栏整数印整数，小数六位有效，空 / 非有限为空串
static func _plain(v: Variant) -> String:
	if v == null:
		return ""
	if v is float or v is int:
		var f := float(v)
		if not is_finite(f):
			return ""
		if f == floorf(f) and absf(f) < 1e15:
			return "%d" % int(f)
		return String.num(f, 6)
	return str(v)


## 每格应有的表格各栏（键 = CSV 表头）
static func csv_want(summary: Dictionary, c: String) -> Dictionary:
	var s: Dictionary = summary["cells"][c]
	var meta: Dictionary = (summary.get("cell_meta", {}) as Dictionary).get(c, {})
	var oc: Dictionary = s["outcomes"]
	var vals := {
		"cell": c, "archetype": meta.get("archetype", ""), "bracket": meta.get("bracket", ""), "tier": meta.get("tier", ""), "enemy": meta.get("enemy", ""),
		"requested": s["requested"], "generated": s["generated"], "simulated": s["simulated"], "valid": s["valid"], "failed": s["failed"],
		"win": oc[BattleMetrics.WIN], "loss": oc[BattleMetrics.LOSS], "draw": oc[BattleMetrics.DRAW], "timeout": oc[BattleMetrics.TIMEOUT],
		"win_rate": _dig(s, ["win_rate", "p"]), "win_lo": _dig(s, ["win_rate", "lo"]), "win_hi": _dig(s, ["win_rate", "hi"]),
		"dur_p10": _dig(s, ["duration", "all", "p10"]), "dur_p50": _dig(s, ["duration", "all", "p50"]), "dur_p90": _dig(s, ["duration", "all", "p90"]),
		"hp_win_p50": _dig(s, ["hp_end", 0, BattleMetrics.WIN, "p50"]), "foe_hp_loss_p50": _dig(s, ["hp_end", 1, BattleMetrics.LOSS, "p50"]),
		"no_hit_rate": _dig(s, ["no_hit", 0, "p"]), "min_hp_p50": _dig(s, ["min_hp", 0, "p50"]),
		"low_hp_time_p50": _dig(s, ["low_hp_time", 0, "p50"]), "first_damage_p50": _dig(s, ["first_damage", 0, "p50"]),
	}
	var out := {}
	for k in vals:
		out[k] = _plain(vals[k])
	return out


## 百分数：四舍五入到整数（半数向上），空为「—」。与原报告的 printf 舍入分开给，比较时两种都列
static func pct_half_up(v: Variant) -> String:
	if v == null:
		return "—"
	return "%d%%" % int(floorf(float(v) * 100.0 + 0.5))


static func _num1(v: Variant) -> String:
	return "—" if v == null else "%.1f" % float(v)


## 每格应有的报告各栏（键 = MD_COLS）；百分数按原报告的格式化（%.0f）还原，另附半数向上的写法
static func md_want(summary: Dictionary, c: String) -> Dictionary:
	var s: Dictionary = summary["cells"][c]
	var oc: Dictionary = s["outcomes"]
	var wr: Variant = s["win_rate"]
	var p := func(v: Variant) -> String: return "—" if v == null else "%.0f%%" % (float(v) * 100.0)
	var d := [_dig(s, ["duration", "all", "p10"]), _dig(s, ["duration", "all", "p50"]), _dig(s, ["duration", "all", "p90"])]
	return {
		"cell": c, "valid_of": "%d / %d" % [int(s["valid"]), int(s["requested"])], "win": p.call(_dig(wr, ["p"])),
		"ci": ("%s～%s" % [p.call(_dig(wr, ["lo"])), p.call(_dig(wr, ["hi"]))]) if wr != null else "—",
		"draw": "%d" % int(oc[BattleMetrics.DRAW]), "timeout": "%d" % int(oc[BattleMetrics.TIMEOUT]),
		"dur": "%s / %s / %s" % [_num1(d[0]), _num1(d[1]), _num1(d[2])],
		"hp_win": p.call(_dig(s, ["hp_end", 0, BattleMetrics.WIN, "p50"])), "foe_hp_loss": p.call(_dig(s, ["hp_end", 1, BattleMetrics.LOSS, "p50"])),
		"no_hit": p.call(_dig(s, ["no_hit", 0, "p"])), "min_hp": p.call(_dig(s, ["min_hp", 0, "p50"])),
		"win_half_up": pct_half_up(_dig(wr, ["p"])),
	}


## CSV 回读：带引号的栏可含分隔号与成对引号；返回 {head, rows: [Array[String]], bad: [{line, why}]}
static func parse_csv(text: String) -> Dictionary:
	var rows: Array = []
	var bad: Array = []
	var row: Array[String] = []
	var cur := ""
	var quoted := false
	var at_start := true
	var i := 0
	var line := 1
	while i < text.length():
		var ch := text[i]
		if quoted:
			if ch == "\"":
				if i + 1 < text.length() and text[i + 1] == "\"":
					cur += "\""
					i += 1
				else:
					quoted = false
			else:
				if ch == "\n":
					line += 1
				cur += ch
		elif ch == "\"" and at_start:
			quoted = true
			at_start = false
		elif ch == ",":
			row.append(cur)
			cur = ""
			at_start = true
		elif ch == "\n":
			row.append(cur)
			rows.append(row)
			row = []
			cur = ""
			at_start = true
			line += 1
		elif ch == "\r":
			pass
		else:
			if ch == "\"":
				bad.append({"line": line, "why": "stray_quote"})
			cur += ch
			at_start = false
		i += 1
	if quoted:
		bad.append({"line": line, "why": "open_quote"})
	if not cur.is_empty() or not row.is_empty():
		row.append(cur)
		rows.append(row)
	var head: Array = rows.pop_front() if not rows.is_empty() else []
	for k in rows.size():
		if (rows[k] as Array).size() != head.size():
			bad.append({"line": k + 2, "why": "width", "want": head.size(), "got": (rows[k] as Array).size()})
	return {"head": head, "rows": rows, "bad": bad}


## 报告回读：「## 每格」下的表，去掉表头与对齐行，按「|」拆栏
static func parse_md(text: String) -> Dictionary:
	var rows: Array = []
	var bad: Array = []
	var inside := false
	var seen := 0
	var lines := text.split("\n")
	for n in lines.size():
		var ln := String(lines[n])
		if ln.begins_with("## "):
			inside = ln == "## 每格"
			seen = 0
			continue
		if not inside or not ln.begins_with("|"):
			continue
		seen += 1
		if seen <= 2:
			continue
		var parts := ln.substr(1, ln.length() - 2).split("|")
		var cols: Array[String] = []
		for p in parts:
			cols.append(String(p).strip_edges())
		if cols.size() != MD_COLS.size():
			bad.append({"line": n + 1, "why": "width", "want": MD_COLS.size(), "got": cols.size()})
		rows.append(cols)
	return {"rows": rows, "bad": bad}


## 首个不同字段：按格顺序、栏顺序找第一处 want != got
static func _first_diff(output: String, want_rows: Array, got_rows: Array, cols: Array) -> Variant:
	for i in maxi(want_rows.size(), got_rows.size()):
		if i >= got_rows.size():
			return {"output": output, "row": i, "cell": want_rows[i]["cell"], "field": "(row)", "want": "present", "got": "missing"}
		if i >= want_rows.size():
			return {"output": output, "row": i, "cell": got_rows[i][0] if (got_rows[i] as Array).size() > 0 else "", "field": "(row)", "want": "absent", "got": "extra"}
		var w: Dictionary = want_rows[i]
		var g: Array = got_rows[i]
		for j in cols.size():
			var got: String = g[j] if j < g.size() else "(none)"
			if String(w[cols[j]]) != got:
				return {"output": output, "row": i, "cell": w["cell"], "field": cols[j], "want": w[cols[j]], "got": got}
	return null


## 两种输出互相对照：同一格的有效、请求、平、超时，胜率按原百分数格式换算后应与报告同
static func _cross(csv_rows: Array, head: Array, md_rows: Array) -> Variant:
	var at := {}
	for j in head.size():
		at[head[j]] = j
	var md_by := {}
	for r in md_rows:
		if (r as Array).size() > 0:
			md_by[r[0]] = r
	for r in csv_rows:
		var row: Array = r
		var c: String = row[at["cell"]] if at.has("cell") and int(at["cell"]) < row.size() else ""
		if not md_by.has(c):
			return {"cell": c, "field": "(row)", "csv": "present", "md": "missing"}
		var m: Array = md_by[c]
		var col := func(name: String) -> String: return row[at[name]] if at.has(name) and int(at[name]) < row.size() else ""
		var vo := "%s / %s" % [col.call("valid"), col.call("requested")]
		if m.size() > 1 and vo != m[1]:
			return {"cell": c, "field": "valid_of", "csv": vo, "md": m[1]}
		var wr: String = col.call("win_rate")
		var pct := "—" if wr == "" else "%.0f%%" % (float(wr) * 100.0)
		if m.size() > 2 and pct != m[2]:
			return {"cell": c, "field": "win", "csv": wr, "md": m[2]}
		if m.size() > 5 and (col.call("draw") != m[4] or col.call("timeout") != m[5]):
			return {"cell": c, "field": "draw/timeout", "csv": "%s/%s" % [col.call("draw"), col.call("timeout")], "md": "%s/%s" % [m[4], m[5]]}
	return null


## 总对照：两种输出若不传就用原报告现印。返回逐格 facts、排序、两种输出各自的首个不同字段、互相对照的首个不同、回读问题
static func check(summary: Dictionary, manifest: Dictionary = {}, title: String = "t", csv_text: Variant = null, md_text: Variant = null, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var csv_s: String = R.csv(summary) if csv_text == null else String(csv_text)
	var md_s: String = R.markdown(summary, manifest, title) if md_text == null else String(md_text)
	var order := order_of(summary)
	var want_csv: Array = []
	var want_md: Array = []
	var facts := {}
	for c in order["text"]:
		var cw := csv_want(summary, c)
		cw["cell"] = c
		want_csv.append(cw)
		want_md.append(md_want(summary, c))
		facts[c] = facts_of(summary["cells"][c])
	var pc := parse_csv(csv_s)
	var pm := parse_md(md_s)
	var head_ok: bool = pc["head"] == Array(R.CSV_HEAD)
	var rounding := []
	for w in want_md:
		if w["win"] != w["win_half_up"]:
			rounding.append({"cell": w["cell"], "printf": w["win"], "half_up": w["win_half_up"]})
	return {
		"on": true, "cells": (order["text"] as Array).size(), "order": order, "facts": facts, "head_ok": head_ok,
		"csv_diff": _first_diff("csv", want_csv, pc["rows"], Array(R.CSV_HEAD)),
		"md_diff": _first_diff("md", want_md, pm["rows"], Array(MD_COLS)),
		"cross_diff": _cross(pc["rows"], pc["head"], pm["rows"]),
		"csv_bad": pc["bad"], "md_bad": pm["bad"], "rounding": rounding,
		"csv": csv_s, "md": md_s,
	}
