extends RefCounted
## MOD-369：难度候选表的逐场配对和分组归属。完整小表与打乱、重复、缺侧、跨档、跨流派、平局；
## 两种分组的样本数、胜率差与时长差，首个无法一一配对的行。只核逐场资格，不打仗。

const K := preload("res://core/run/mod_369/mod369_keys.gd")
const P := preload("res://core/run/mod_369/mod369_pairs.gd")


static func _r(id: String, b: int, t: int, arch: String, outcome: String, dur: float, valid: bool = true) -> Dictionary:
	return {"case_id": id, "bracket": b, "tier": t, "archetype": arch, "valid": valid, "outcome": outcome, "duration": dur}


static func _full() -> Array:
	var base: Array = []
	var vary: Array = []
	var W := BattleMetrics.WIN
	var L := BattleMetrics.LOSS
	var n := 0
	for arch in ["burst", "rapid"]:
		for bt in [[0, 0], [1, 1], [0, 1]]:
			for i in 3:
				var id := "c%03d" % n
				n += 1
				base.append(_r(id, bt[0], bt[1], arch, W if i < 2 else L, 10.0 + i))
				vary.append(_r(id, bt[0], bt[1], arch, W if i < 1 else L, 12.0 + i))
	return [base, vary]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-369 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(P.check([], [], false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_full(t: TestCase) -> void:
	t.begin("MOD-369 · 完整小表：一一配对，两种分组与原 compare 逐格一致；打乱顺序结果不变")
	var f := _full()
	var r := P.check(f[0], f[1])
	t.eq([r["same"], r["match"]["counts"], r["match"]["first_bad"]], [true, {"paired": 18}, null], "18 场全部一一配对，三格与原表一致")
	var c0: Dictionary = r["cells"][0]
	t.eq([c0["key"], c0["n"], c0["pairs_win"]], ["0/0/", 6, 6], "段 0 档 0：两路合起来 6 场")
	t.check(absf(float(c0["win_diff"]) + 1.0 / 3.0) < 1e-9 and absf(float(c0["dur_diff"]) - 2.0) < 1e-9, "胜率差 −1/3、时长差 +2 秒（%s / %s）" % [str(c0["win_diff"]), str(c0["dur_diff"])])
	var ra := P.check(f[0], f[1], true)
	t.eq([ra["same"], ra["cells"].size()], [true, 6], "按流派再分：6 格，与原表一致")
	t.eq(r["order"], ["0/0/", "0/1/", "1/1/"], "原表格顺序：段 0 档 0、段 0 档 1、段 1 档 1")
	var shuffled: Array = (f[1] as Array).duplicate()
	shuffled.reverse()
	var base_sh: Array = (f[0] as Array).duplicate()
	base_sh.shuffle()
	var rs := P.check(base_sh, shuffled)
	t.check(rs["same"], "两侧都打乱：仍与原表一致")
	t.eq((rs["cells"] as Array).map(func(c: Dictionary) -> Array: return [c["key"], c["n"], c["win_diff"]]).size(), 3, "打乱后仍是三格")
	var by := {}
	for c in rs["cells"]:
		by[c["key"]] = c["win_diff"]
	t.check(absf(float(by["0/0/"]) - float(c0["win_diff"])) < 1e-9, "打乱后同格胜率差不变")


static func run_odd(t: TestCase) -> void:
	t.begin("MOD-369 · 重复、缺侧、跨档、跨流派、平局：逐场分类，首个无法一一配对的行")
	var W := BattleMetrics.WIN
	var L := BattleMetrics.LOSS
	var base: Array = [_r("a", 0, 0, "burst", W, 10.0), _r("b", 0, 0, "burst", L, 10.0), _r("c", 0, 0, "burst", W, 10.0), _r("d", 1, 1, "burst", W, 8.0)]
	# 重复覆盖：改后 a 出现两次
	var dup := P.check(base, [_r("a", 0, 0, "burst", L, 11.0), _r("a", 0, 0, "burst", L, 11.0), _r("b", 0, 0, "burst", L, 11.0), _r("c", 0, 0, "burst", W, 11.0), _r("d", 1, 1, "burst", W, 9.0)])
	t.check(dup["same"], "重复覆盖：独立格与原表一致（原表照算两次）")
	var d0: Dictionary = dup["cells"][0]
	t.eq([d0["n"], d0["strict_n"], dup["match"]["counts"].get("dup_var"), dup["match"]["first_bad"]], [4, 3, 1, {"side": "var", "i": 1, "case_id": "a", "why": "dup_var"}],
		"a 在改后出现两次：原表 n 4，一一对应只有 3；首个无法一一配对的是改后第 2 行")
	t.check(absf(float(d0["win_diff"]) + 0.5) < 1e-9 and absf(float(d0["strict_win_diff"]) + 1.0 / 3.0) < 1e-9, "重复把胜率差从 −1/3 拉到 −1/2")
	# 基线重复：后一条顶掉前一条
	var b2: Array = base.duplicate()
	b2.append(_r("a", 0, 0, "burst", L, 10.0))
	var bd := P.check(b2, [_r("a", 0, 0, "burst", L, 11.0)])
	t.eq([bd["same"], bd["match"]["base_dups"], bd["cells"][0]["base_win"]], [true, [{"case_id": "a", "kept": 4, "dropped": 0}], 0.0], "基线 a 两条：用的是后一条（输），前一条丢掉，单列")
	# 缺侧
	var miss := P.check(base, [_r("a", 0, 0, "burst", W, 11.0), _r("zz", 0, 0, "burst", W, 11.0)])
	t.eq([miss["same"], miss["match"]["counts"], miss["match"]["missing_var"], miss["match"]["first_bad"]["why"]],
		[true, {"paired": 1, "no_base": 1}, ["b", "c", "d"], "no_base"], "缺基线的 zz 原表跳过；缺改后的 b、c、d 原表不提，本表单列")
	var only_base := P.check(base, [_r("a", 0, 0, "burst", W, 11.0)])
	t.eq(only_base["match"]["first_bad"], {"side": "base", "i": 1, "case_id": "b", "why": "no_var"}, "改后少场：首个无法配对的是基线 b")
	# 跨档：改后 d 记成段 1 档 2，原表按改后归格
	var drift := P.check(base, [_r("d", 1, 2, "burst", W, 9.0)])
	t.eq([drift["same"], drift["match"]["rows"][0]["status"], drift["cells"][0]["key"]], [true, "drift", "1/2/"], "档位漂移：基线段 1 档 1，改后档 2，原表归进 1/2")
	# 跨流派
	var arch := P.check(base, [_r("a", 0, 0, "rapid", W, 11.0)], true)
	t.eq([arch["same"], arch["match"]["rows"][0]["notes"], arch["cells"][0]["key"], arch["match"]["first_bad"]["why"]], [true, ["arch_drift"], "0/0/rapid", "arch_drift"], "跨流派：基线 burst，改后 rapid，按流派分组时原表归进 rapid")
	# 平局与无效
	var draw := P.check(base, [_r("a", 0, 0, "burst", BattleMetrics.DRAW, 11.0), _r("b", 0, 0, "burst", W, 0.0, false)])
	var c: Dictionary = draw["cells"][0]
	t.eq([draw["same"], c["n"], c["pairs_win"], c["win"], c["win_diff"]], [true, 2, 1, 0.0, -1.0], "平局按没赢记 0；无效场不进配对（n 2，可配对 1）")
	t.eq(draw["match"]["rows"][1]["notes"], ["invalid_side"], "无效一侧单记")


static func run_order(t: TestCase) -> void:
	t.begin("MOD-369 · 多档顺序：原表按 段 × 10 + 档 排，档 10 起与下一段撞")
	var W := BattleMetrics.WIN
	var base: Array = [_r("x", 1, 0, "burst", W, 5.0), _r("y", 0, 10, "burst", W, 5.0), _r("z", 0, 2, "burst", W, 5.0)]
	var r := P.check(base, base.duplicate())
	t.check(r["same"], "三格与原表一致")
	t.eq(r["order_numeric"], ["0/2/", "0/10/", "1/0/"], "按（段, 档）数字排：0/2、0/10、1/0")
	t.eq([r["order"], r["order_same"]], [["0/2/", "1/0/", "0/10/"], false], "原表顺序：段 1 档 0 排在段 0 档 10 前（两者排序键都是 10，谁先谁后看输入）")
	var empty := P.check([], [])
	t.eq([empty["same"], empty["cells"], empty["match"]["first_bad"]], [true, [], null], "两份都空：没有格，也没有不能配对的行")
