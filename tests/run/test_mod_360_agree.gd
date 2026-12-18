extends RefCounted
## MOD-360：实验明细与两种汇总报告的一致性。零场、无胜、缺项、带引号和分隔号的名称、百分比舍入与多档顺序；
## 回读两种输出并按键定位首个不同字段。汇总用原 BalanceExperiment.summarize 从逐场小表印出，不打仗。

const K := preload("res://core/run/mod_360/mod360_keys.gd")
const A := preload("res://core/run/mod_360/mod360_agree.gd")


static func _row(cell: String, n: int, outcome: String, dur: float, hp: Array) -> Dictionary:
	return {"case_id": "%s#%d" % [cell, n], "cell": cell, "group": "", "archetype": cell.get_slice("/", 0), "bracket": 0, "tier": 0, "pair_id": "i%d" % n,
		"stage": "", "error": "", "simulated": true, "valid": true, "outcome": outcome, "duration": dur, "hp_end": hp, "metrics": {}}


static func _fail(cell: String, n: int) -> Dictionary:
	return {"case_id": "%s#f%d" % [cell, n], "cell": cell, "group": "", "archetype": "", "bracket": 0, "tier": 0, "pair_id": "f%d" % n,
		"stage": "generate", "error": "no_node", "simulated": false, "valid": false}


static func _small() -> Dictionary:
	var cases: Array = []
	var W := BattleMetrics.WIN
	var L := BattleMetrics.LOSS
	for i in 4:
		cases.append(_row("burst/0/t2", i, W if i < 3 else L, 10.0 + i, [0.5 + 0.1 * i, 0.0] if i < 3 else [0.0, 0.25]))
	for i in 8:
		cases.append(_row("burst/0/t10", i, W if i == 0 else L, 20.0, [0.4, 0.0] if i == 0 else [0.0, 0.6]))
	cases.append(_fail("tank/1/t3", 0))
	cases.append(_fail("tank/1/t3", 1))
	cases.append(_row("tank/1/t4", 0, L, 5.0, [0.0, 0.9]))
	cases.append(_row("tank/1/t4", 1, L, 7.0, [0.0, 0.7]))
	var meta := {}
	for c in ["burst/0/t2", "burst/0/t10", "tank/1/t3", "tank/1/t4"]:
		meta[c] = {"archetype": c.get_slice("/", 0), "bracket": int(c.get_slice("/", 1)), "tier": int(c.get_slice("/", 2).trim_prefix("t")), "enemy": ""}
	return BalanceExperiment.summarize({"cases": cases, "cells": meta})


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-360 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(A.check(_small(), {}, "t", null, null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-360 · 真实小表：零场、无胜、缺项、多档顺序，两种输出与独立还原一致")
	var s := _small()
	var r := A.check(s)
	t.eq([r["cells"], r["head_ok"], r["csv_diff"], r["md_diff"], r["cross_diff"], r["csv_bad"], r["md_bad"]], [4, true, null, null, null, [], []],
		"4 格：表头对、两种输出与独立还原逐栏一致、互相也一致")
	t.eq(r["order"]["text"], ["burst/0/t10", "burst/0/t2", "tank/1/t3", "tank/1/t4"], "原报告按格名字符串排：t10 排在 t2 前面")
	t.eq([r["order"]["numeric"][0], r["order"]["same"]], ["burst/0/t2", false], "按档数字排时 t2 在前：两种顺序不同，单列")
	var f: Dictionary = r["facts"]
	t.eq([f["burst/0/t2"]["state"], f["burst/0/t2"]["wins"], f["burst/0/t2"]["valid"]], ["ok", 3, 4], "t2：4 场 3 胜")
	t.eq([f["tank/1/t3"]["state"], f["tank/1/t3"]["valid"], f["tank/1/t3"]["requested"]], ["no_valid", 0, 2], "零场：请求 2、有效 0，胜率空")
	t.eq([f["tank/1/t4"]["state"], f["tank/1/t4"]["wins"]], ["no_win", 0], "无胜：有效 2 场、0 胜，与零场分开")
	t.check((f["tank/1/t3"]["missing"] as Array).has("dur_p50") and (f["tank/1/t4"]["missing"] as Array).has("hp_win_p50"), "缺项：零场没有时长，无胜没有赢时余血（%s / %s）" % [str(f["tank/1/t3"]["missing"]), str(f["tank/1/t4"]["missing"])])
	var csv := A.parse_csv(r["csv"])
	var zero: Array = csv["rows"][2]
	var at := Array(BalanceReport.CSV_HEAD)
	t.eq([zero[at.find("valid")], zero[at.find("win_rate")], zero[at.find("win_lo")], zero[at.find("dur_p50")]], ["0", "", "", ""], "零场在表格里：有效 0，胜率与区间、时长留空，不写 0")
	var nowin: Array = csv["rows"][3]
	t.eq([nowin[at.find("win_rate")], nowin[at.find("hp_win_p50")]], ["0", ""], "无胜：胜率 0（有分母），赢时余血空")
	var md := A.parse_md(r["md"])
	t.eq([md["rows"][2][2], md["rows"][2][3], md["rows"][2][6]], ["—", "—", "— / — / —"], "零场在报告里：胜率、区间、时长都是「—」")
	t.eq([md["rows"][3][2], md["rows"][3][7]], ["0%", "—"], "无胜：报告胜率 0%、赢时余血「—」")
	t.eq([csv["rows"][1][at.find("win_rate")], md["rows"][1][2]], ["0.75", "75%"], "单位：表格是比例 0.75，报告是百分数 75%")
	var w10: Dictionary = A.md_want(s, "burst/0/t10")
	t.eq([csv["rows"][0][at.find("win_rate")], md["rows"][0][2], w10["win_half_up"]], ["0.125", w10["win"], "13%"], "舍入：1 / 8 = 12.5%%，报告照原格式印「%s」，半数向上是 13%%" % w10["win"])
	t.eq((r["rounding"] as Array).map(func(x: Dictionary) -> String: return x["cell"]), ["burst/0/t10"] if w10["win"] != "13%" else [], "两种舍入不同的格单列")
	var back: Dictionary = JSON.parse_string(JSON.stringify(s))
	var rb := A.check(back)
	t.eq([rb["csv_diff"], rb["md_diff"], rb["cross_diff"], rb["csv"] == r["csv"], rb["md"] == r["md"]], [null, null, null, true, true], "汇总经 JSON 读回（整数变浮点）：两种输出不变，仍一致")


static func run_names(t: TestCase) -> void:
	t.begin("MOD-360 · 带引号和分隔号的名称、竖线名称")
	var cases: Array = [_row("a,b/0/t1", 0, BattleMetrics.WIN, 3.0, [0.5, 0.0]), _row("p|q/0/t1", 0, BattleMetrics.LOSS, 4.0, [0.0, 0.5])]
	var meta := {
		"a,b/0/t1": {"archetype": "say \"hi\", ok", "bracket": 0, "tier": 1, "enemy": "x,y"},
		"p|q/0/t1": {"archetype": "p", "bracket": 0, "tier": 1, "enemy": ""},
	}
	var s := BalanceExperiment.summarize({"cases": cases, "cells": meta})
	var r := A.check(s)
	t.check(String(r["csv"]).contains("\"a,b/0/t1\",\"say \"\"hi\"\", ok\""), "表格：含分隔号的格名与带引号的名称照 CSV 规矩加引号、引号成对")
	t.eq([r["csv_diff"], r["csv_bad"]], [null, []], "表格回读：分隔号和引号都还原，与独立还原一致")
	var pc := A.parse_csv(r["csv"])
	var at := Array(BalanceReport.CSV_HEAD)
	t.eq([pc["rows"][0][at.find("archetype")], pc["rows"][0][at.find("enemy")]], ["say \"hi\", ok", "x,y"], "名称原样读回")
	t.eq((r["md_bad"] as Array).size(), 1, "报告：格名里的竖线没有转义，那一行多出一栏（%s）" % str(r["md_bad"]))
	t.eq([r["md_diff"]["cell"], r["md_diff"]["field"]], ["p|q/0/t1", "cell"], "报告首个不同字段：竖线格的格名被拆开")
	t.eq(r["cross_diff"]["cell"], "p|q/0/t1", "互相对照：竖线格在报告里找不到同名行")


static func run_tamper(t: TestCase) -> void:
	t.begin("MOD-360 · 回读定位：改动一栏，按格与栏名找到首个不同字段")
	var s := _small()
	var csv := BalanceReport.csv(s)
	var md := BalanceReport.markdown(s, {}, "t")
	var lines := csv.split("\n")
	var cols := lines[2].split(",")
	var at := Array(BalanceReport.CSV_HEAD).find("draw")
	cols[at] = "9"
	lines[2] = ",".join(cols)
	var r := A.check(s, {}, "t", "\n".join(lines), md)
	t.eq([r["csv_diff"]["cell"], r["csv_diff"]["field"], r["csv_diff"]["want"], r["csv_diff"]["got"]], ["burst/0/t2", "draw", "0", "9"], "表格：t2 的 draw 栏被改，定位到这一格这一栏")
	t.eq([r["md_diff"], r["cross_diff"]["cell"], r["cross_diff"]["field"]], [null, "burst/0/t2", "draw/timeout"], "报告没动；两种输出互相对照在同一格的平 / 超时上不同")
	var md2 := md.replace("| burst/0/t2 | 4 / 4 | 75% |", "| burst/0/t2 | 4 / 4 | 76% |")
	t.check(md2 != md, "报告里确有这一行")
	var r2 := A.check(s, {}, "t", csv, md2)
	t.eq([r2["md_diff"]["cell"], r2["md_diff"]["field"], r2["md_diff"]["got"], r2["cross_diff"]["field"]], ["burst/0/t2", "win", "76%", "win"], "报告：胜率栏被改，定位到 win")
	var short := "\n".join(csv.split("\n").slice(0, 3)) + "\n"
	var r3 := A.check(s, {}, "t", short, md)
	t.eq([r3["csv_diff"]["cell"], r3["csv_diff"]["field"], r3["csv_diff"]["got"]], ["tank/1/t3", "(row)", "missing"], "表格少了后两行：首个不同是第三格整行缺")
	var r4 := A.check(s, {}, "t", "cell,x\n", md)
	t.check(not r4["head_ok"], "表头不对单列")
	t.eq(A.parse_csv("a,b\n\"open,1\n")["bad"][0]["why"], "open_quote", "引号没合上单列")
