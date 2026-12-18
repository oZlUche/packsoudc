extends RefCounted
## MOD-356：按局抽样与配对差值区间。长短局混合、单局、空组、重复值、缺测、全同差值、两侧对调；
## 固定种子复跑；估计方向、分位插值、区间端点、局数；缺样本与零分开。只对照原统计，不重做对战。

const K := preload("res://core/run/mod_356/mod356_keys.gd")
const C := preload("res://core/run/mod_356/mod356_clusters.gd")
const S := preload("res://core/run/calibration/balance_statistics.gd")


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-356 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(C.by_runs([1.0], ["a"], 50, 1, {K.KEY: false}), {"on": false, "why": "set"}, "按局：关了只给开关结果")
	t.eq(C.by_pairs([[1.0, 0.0]], 50, 1, {K.KEY: "x"}), {"on": false, "why": "bad_value"}, "逐对：坏值只给开关结果")


static func _all_same(t: TestCase, r: Dictionary, tag: String) -> void:
	for k in r["same"]:
		t.check(r["same"][k], "%s：%s 与原统计一致（原 %s，独立 %s / %s）" % [tag, k, str(r["orig"]), str(r["view"].get("row_mean", r["view"].get("diff"))), str(r["mine"])])


static func run_clusters(t: TestCase) -> void:
	t.begin("MOD-356 · 按局抽整组：长短局混合、单局、空组、重复值、缺测")
	# 长短局混合：甲局 8 行都是 1，乙局 1 行是 10
	var vals: Array = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 10.0]
	var cls: Array = ["long", "long", "long", "long", "long", "long", "long", "long", "short"]
	var r := C.by_runs(vals, cls, 500, 7)
	_all_same(t, r, "长短局混合")
	var v: Dictionary = r["view"]
	t.eq([v["n"], v["clusters"], v["row_mean"], v["group_mean"]], [9, 2, 2.0, 5.5], "按行平均 2，与按局平均 5.5 分开列")
	t.eq([v["groups"][0]["n"], v["groups"][1]["n"]], [8, 1], "每局实际入样数：长局 8、短局 1")
	t.eq([r["mine"]["draws_n"]["min"], r["mine"]["draws_n"]["max"]], [2, 16], "整局抽：每轮入样数在 2（两次短局）到 16（两次长局）之间")
	t.check(float(r["orig"]["lo"]) <= 2.0 and float(r["orig"]["hi"]) >= 2.0 and float(r["orig"]["hi"]) <= 10.0, "区间含估计、上端不过 10：%s" % str(r["orig"]))
	t.eq(r["dir"], "up", "估计方向：大于 0")
	var again := C.by_runs(vals, cls, 500, 7)
	t.eq([again["orig"]["lo"], again["orig"]["hi"]], [r["orig"]["lo"], r["orig"]["hi"]], "固定种子复跑：端点相同")
	t.check([1.0, 2.0, 10.0].has(float(r["orig"]["lo"])) and [1.0, 2.0, 10.0].has(float(r["orig"]["hi"])), "两局整抽只抽得出 1、2、10 三种平均，端点落在其中：%s" % str([r["orig"]["lo"], r["orig"]["hi"]]))
	# 单局：每轮都抽到同一局，区间收成一点
	var one := C.by_runs([3.0, 5.0, 4.0], ["x", "x", "x"], 200, 1)
	_all_same(t, one, "单局")
	t.eq([one["view"]["clusters"], one["orig"]["lo"], one["orig"]["hi"]], [1, 4.0, 4.0], "单局：只有 1 局，区间两端都是 4")
	# 空组与缺测：组 b 只有 null，不算局；行级缺测单记
	var miss := C.by_runs([2.0, null, null, 4.0], ["a", "a", "b", "c"], 200, 3)
	_all_same(t, miss, "缺测")
	t.eq([miss["view"]["n"], miss["view"]["clusters"], miss["orig"]["clusters"]], [2, 2, 2], "缺测：入样 2 个值、2 局；全缺的组不算局")
	t.eq((miss["view"]["dropped"] as Array).map(func(d: Dictionary) -> Array: return [d["row"], d["why"]]), [[1, "missing"], [2, "missing"]], "丢掉的行与原因单列")
	t.eq([miss["view"]["groups"][1]["id"], miss["view"]["groups"][1]["n"], miss["view"]["groups"][1]["mean"]], ["b", 0, null], "空组照列出来，入样 0、均值空，不是 0")
	# 全部缺测：缺样本，不是零
	var none := C.by_runs([null, null], ["a", "b"], 100, 1)
	_all_same(t, none, "全缺")
	t.eq([none["why"], none["orig"]["mean"], none["orig"]["lo"], none["dir"]], ["no_samples", null, null, "none"], "全缺：没有样本，均值与端点都空、方向 none")
	var zero := C.by_runs([0.0, 0.0], ["a", "b"], 100, 1)
	t.eq([zero["why"], zero["orig"]["mean"], zero["orig"]["lo"], zero["orig"]["hi"], zero["dir"]], ["ok", 0.0, 0.0, 0.0, "zero"], "全是 0：有样本、估计 0，方向 zero，与缺样本分开")
	var empty := C.by_runs([], [], 100, 1)
	t.eq([empty["why"], empty["orig"]["n"], empty["orig"]["clusters"]], ["no_rows", 0, 0], "没有行：单列 no_rows")
	# 重复值：同一局重复的值都算样本；不同局同值也不合并
	var dup := C.by_runs([5.0, 5.0, 5.0], ["a", "a", "b"], 200, 2)
	_all_same(t, dup, "重复值")
	t.eq([dup["view"]["n"], dup["view"]["groups"][0]["n"], dup["orig"]["lo"], dup["orig"]["hi"]], [3, 2, 5.0, 5.0], "重复值：3 个都入样，局 a 两个；全同值区间收成 5")
	# 行数不对齐：多出来的值没有局号，原统计默默截断
	var odd := C.by_runs([1.0, 2.0, 9.0], ["a", "b"], 100, 1)
	_all_same(t, odd, "行数不对齐")
	t.eq([odd["view"]["n"], odd["view"]["unpaired_rows"]], [2, {"values": 1, "clusters": 0}], "值比局号多 1 行：那一行不入样，单列出来")
	# 非有限值：原统计只滤 null，NaN 进了组也算一局
	var nan := C.by_runs([1.0, NAN, 3.0], ["a", "b", "c"], 100, 1)
	t.eq([nan["view"]["clusters"], nan["orig_clusters_counted"], nan["orig"]["n"]], [2, 3, 3], "NaN：独立表只算 2 局 2 个值；原统计记 3 局 3 个值")
	t.eq((nan["view"]["bad_kept"] as Array), [{"row": 1, "why": "not_finite"}], "原统计会收进去的非有限行单列")
	t.check(not nan["same"]["n"] and nan["same"]["mean"], "NaN：样本数对不上，均值（原统计先滤掉非有限）仍一致")
	t.eq([vals.size(), cls.size(), vals[8]], [9, 9, 10.0], "原输入不变")


static func run_pairs(t: TestCase) -> void:
	t.begin("MOD-356 · 逐对取差：缺测、全同差值、两侧对调、固定种子复跑")
	var pairs: Array = [[10.0, 7.0], [5.0, 6.0], [8.0, 4.0], [3.0, 3.0], [9.0, null], [null, 2.0], [1.0]]
	var r := C.by_pairs(pairs, 500, 11)
	_all_same(t, r, "逐对")
	var v: Dictionary = r["view"]
	t.eq((v["rows"] as Array).map(func(x: Dictionary) -> String: return x["why"]), ["ok", "ok", "ok", "ok", "missing_b", "missing_a", "short"], "每对：入样或丢掉的原因")
	t.eq([v["n"], v["diffs"], v["diff"], r["dir"]], [4, [3.0, -1.0, 4.0, 0.0], 1.5, "up"], "4 对入样，差 = 前减后，平均 1.5")
	t.check(float(r["orig"]["lo"]) <= 1.5 and float(r["orig"]["hi"]) >= 1.5, "区间含估计：%s" % str(r["orig"]))
	var sw := C.by_pairs(C.swapped(pairs), 500, 11)
	_all_same(t, sw, "对调")
	t.eq([sw["view"]["diff"], sw["dir"], sw["view"]["n"]], [-1.5, "down", 4], "两侧对调：差值反号、方向反、对数不变")
	t.check(absf(float(sw["orig"]["lo"]) + float(r["orig"]["hi"])) < 1e-9 and absf(float(sw["orig"]["hi"]) + float(r["orig"]["lo"])) < 1e-9, "对调后同种子：区间两端互换并反号")
	var again := C.by_pairs(pairs, 500, 11)
	t.eq([again["orig"]["lo"], again["orig"]["hi"]], [r["orig"]["lo"], r["orig"]["hi"]], "固定种子复跑：端点相同")
	var flat := C.by_pairs([[4.0, 2.0], [7.0, 5.0], [3.0, 1.0]], 200, 1)
	_all_same(t, flat, "全同差值")
	t.eq([flat["view"]["all_same"], flat["orig"]["lo"], flat["orig"]["hi"]], [true, 2.0, 2.0], "全同差值：区间收成 2")
	var tie := C.by_pairs([[4.0, 4.0], [1.0, 1.0]], 200, 1)
	t.eq([tie["why"], tie["view"]["diff"], tie["dir"], tie["orig"]["lo"]], ["ok", 0.0, "zero", 0.0], "差值全是 0：方向 zero")
	var none := C.by_pairs([[null, 1.0], [2.0]], 200, 1)
	_all_same(t, none, "无对")
	t.eq([none["why"], none["orig"]["diff"], none["orig"]["lo"], none["dir"]], ["no_samples", null, null, "none"], "一对都不成：缺样本，不是 0")
	t.eq(C.by_pairs([], 10, 1)["why"], "no_rows", "没有对：单列 no_rows")
	var wide: Array = []
	for i in 20:
		wide.append([float(i * i) * 0.37, 0.0])
	var o1 := S.paired_bootstrap(wide, 500, 11)
	var o2 := S.paired_bootstrap(wide, 500, 12)
	t.check(o2["lo"] != o1["lo"] or o2["hi"] != o1["hi"], "换种子端点会变（不是写死的）：%s / %s" % [str([o2["lo"], o2["hi"]]), str([o1["lo"], o1["hi"]])])
	var nan := C.by_pairs([[1.0, 0.0], [INF, 1.0]], 100, 1)
	t.eq([nan["view"]["n"], nan["orig"]["n"], nan["view"]["bad_kept"]], [1, 2, [1]], "无限：独立表丢掉那一对；原统计照收，样本数对不上")
	t.eq(pairs[4], [9.0, null], "原输入不变")


static func run_quantiles(t: TestCase) -> void:
	t.begin("MOD-356 · 分位插值：R-7 的位置与权重，空表与重复值")
	var vals: Array = [4.0, null, 1.0, 3.0, 2.0]
	var q := S.quantiles(vals)
	var p10 := C.quantile_view(vals, 0.1)
	t.eq([p10["n"], absf(float(p10["h"]) - 0.3) < 1e-9, p10["lo"], p10["hi"]], [4, true, 0, 1], "p10：4 个值，h = 3 × 0.1 = 0.3，在第 0、1 个之间")
	t.check(absf(float(p10["value"]) - 1.3) < 1e-9 and absf(float(q["p10"]) - 1.3) < 1e-9, "p10 = 1 + 0.3 × (2 − 1) = 1.3，与原统计同")
	var p50 := C.quantile_view(vals, 0.5)
	t.eq([p50["h"], p50["value"], q["p50"], q["n"]], [1.5, 2.5, 2.5, 4], "p50：h 1.5，插值 2.5；缺测不计入 n")
	var p90 := C.quantile_view(vals, 0.9)
	t.check(absf(float(p90["value"]) - 3.7) < 1e-9 and absf(float(q["p90"]) - 3.7) < 1e-9, "p90 = 3.7")
	var one := C.quantile_view([6.0], 0.9)
	t.eq([one["h"], one["lo"], one["hi"], one["value"], S.quantiles([6.0])["p90"]], [0.0, 0, 0, 6.0, 6.0], "单个值：各分位都是它本身")
	var e := C.quantile_view([null], 0.5)
	t.eq([e["n"], e["value"], S.quantiles([])["p50"]], [0, null, null], "空表：分位为空，不是 0")
	var rep := S.quantiles([2.0, 2.0, 2.0, 9.0])
	t.eq([rep["p10"], rep["p50"]], [2.0, 2.0], "重复值：插在两个相同值之间仍是 2")
	t.check(absf(float(C.quantile_view([2.0, 2.0, 2.0, 9.0], 0.9)["value"]) - float(rep["p90"])) < 1e-9, "p90 与原统计同（%s）" % str(rep["p90"]))
