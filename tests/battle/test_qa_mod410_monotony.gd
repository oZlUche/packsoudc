extends RefCounted
## QA-Entrust-Coverage MOD-410：[method BalanceMatrix.markdown] 单调性提示用胜场与有效场次精确比较两方向，严格超过 5 个百分点才报。
## 20 / 100 / 300 场、混合分母、恰差 5、上下各差一胜、缺格、无有效场、缺原始计数的旧输入。


static func _cell(w: int, n: int) -> Dictionary:
	return {"wins": w, "fights": n, "draws": 0, "rate": float(w) / n if n > 0 else 0.0, "duration": 0.0, "hp_left": 0.0}


## 缺原始场次的旧输入：只有记下的胜率（胜场只给第三张表看「有没有赢过」，没有分母，不能拿来比）
static func _old(rate: float) -> Dictionary:
	return {"wins": 1, "rate": rate, "duration": 0.0, "hp_left": 0.0}


## JSON 读回的格子：计数是浮点
static func _json(w: int, n: int) -> Dictionary:
	return JSON.parse_string(JSON.stringify(_cell(w, n)))


## [名, 低格, 高格, 该报]：低格放档 1 / 段 2，高格放档 2 / 段 1 —— 档向看「反升」，段向看「反降」
static func _cases() -> Array:
	return [
		["20 场恰差 5 · 50→55", _cell(10, 20), _cell(11, 20), false],
		["20 场恰差 5 · 45→50", _cell(9, 20), _cell(10, 20), false],
		["20 场多一胜 · 50→60", _cell(10, 20), _cell(12, 20), true],
		["100 场恰差 5 · 50→55", _cell(50, 100), _cell(55, 100), false],
		["100 场恰差 5 · 45→50", _cell(45, 100), _cell(50, 100), false],
		["100 场少一胜 · 50→54", _cell(50, 100), _cell(54, 100), false],
		["100 场多一胜 · 50→56", _cell(50, 100), _cell(56, 100), true],
		["300 场恰差 5 · 50→55", _cell(150, 300), _cell(165, 300), false],
		["300 场恰差 5 · 45→50", _cell(135, 300), _cell(150, 300), false],
		["300 场少一胜 · 164", _cell(150, 300), _cell(164, 300), false],
		["300 场多一胜 · 166", _cell(150, 300), _cell(166, 300), true],
		["混合 20 / 100 恰差 5", _cell(10, 20), _cell(55, 100), false],
		["混合 100 / 300 恰差 5", _cell(45, 100), _cell(150, 300), false],
		["混合 20 / 100 多一胜", _cell(10, 20), _cell(56, 100), true],
		["混合 300 / 20 多一胜", _cell(150, 300), _cell(12, 20), true],
		["无有效场 · 低格 0 场", _cell(0, 0), _cell(20, 20), false],
		["无有效场 · 高格 0 场", _cell(0, 20), _cell(0, 0), false],
		["旧输入恰差 5 · 0.50→0.55", _old(0.50), _old(0.55), false],
		["旧输入多 · 0.50→0.56", _old(0.50), _old(0.56), true],
		["旧输入低格 + 新输入高格恰差 5", _old(0.45), _cell(10, 20), false],
		["JSON 读回恰差 5 · 50→55", _json(50, 100), _json(55, 100), false],
		["JSON 读回多一胜 · 50→56", _json(50, 100), _json(56, 100), true],
	]


static func _data(cases: Array) -> Dictionary:
	var data := {"tiers": [1, 2], "brackets": [1, 2], "steps": {}, "cells": {}, "archetypes": [], "groups": {}}
	for i in cases.size():
		var a := "case%d" % i
		data["archetypes"].append(a)
		data["cells"][a + "/1"] = {1: cases[i][1], 2: cases[i][2]}
		data["cells"][a + "/2"] = {2: cases[i][1]}
	return data


static func run_both_directions(t: TestCase) -> void:
	t.begin("MOD-410 · 档向反升、段向反降：严格超过 5 个百分点才报（整数精确比较，旧输入按记下的胜率）")
	var cases := _cases()
	var md := BalanceMatrix.markdown(_data(cases), "QA410", [] as Array[String])
	for i in cases.size():
		var want: bool = cases[i][3]
		t.eq([md.contains("- case%d 段 1：" % i), md.contains("- case%d 档 2：" % i)], [want, want], "%s：档向 / 段向%s" % [cases[i][0], "报" if want else "不报"])


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-410 · 缺格不跨比；全不报时写「没有反着走」")
	var data := {"tiers": [1, 2, 3], "brackets": [1, 2], "steps": {}, "cells": {}, "archetypes": ["gap"], "groups": {}}
	data["cells"]["gap/1"] = {1: _cell(10, 20), 3: _cell(20, 20)}
	data["cells"]["gap/2"] = {2: _cell(0, 20)}
	var md := BalanceMatrix.markdown(data, "QA410", [] as Array[String])
	t.eq([md.contains("- gap 段 1：档 1 → 档 3"), md.contains("- gap 段 1："), md.contains("- gap 档 2：")], [false, false, false], "缺档 2：档 1 与档 3 不跨比；段向缺格不比")
	t.check(md.contains("没有反着走超过 5 个百分点的格子。"), "全不报的结语")
	var plain := BalanceMatrix.markdown(_data([["恰差 5", _cell(50, 100), _cell(55, 100), false]]), "QA410", [] as Array[String])
	t.check(plain.contains("| 50%★ | 55% |"), "胜率表照旧显示 50% / 55%（舍入不变）")
