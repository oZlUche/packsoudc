## MOD-575：环图候选连边的分项计数与计时；采样版、计数版与原版、重放对齐（最终图、次数、拒因、逐次随机状态与边序），计数自洽
extends RefCounted

const X := preload("res://core/run/mod_575/mod575_profile.gd")
const G := preload("res://core/run/mod_575/mod575_gen.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod575Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod575Config.from({"map.link_profile_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod575Config.from({"map.link_profile_detail": "x"})).get("why", "")), "invalid", "非布尔")
	var c := Mod575Config.from({"map.link_profile_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod575Run.restore(JSON.parse_string(JSON.stringify(Mod575Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod575Run.restore({}).why(), "", "旧档无键 = 缺省开")


static func run_stats(t: TestCase) -> void:
	t.begin("统计：中位数、P95、相关")
	t.eq(X.median([3, 1, 2]), 2.0, "奇数个")
	t.eq(X.pct(range(1, 21), 0.95), 19.0, "20 个取第 19 个")
	t.check(is_equal_approx(X.pearson([1, 2, 3], [2, 4, 6]), 1.0), "完全正相关")
	t.check(is_equal_approx(X.pearson([1, 2, 3], [3, 2, 1]), -1.0), "完全负相关")


## 一次尝试的计数自洽：结果分类合计 = 请求数；交叉查询按角色合计 = 次数；块名合法、非负、合计不超过候选连边总时
static func _consistent(one: Dictionary) -> Array:
	var bad: Array = []
	var sum := 0
	for b in one["time"]:
		if not G.BLOCKS.has(String(b)) or int(one["time"][b]) < 0:
			bad.append("块 " + String(b))
		sum += int(one["time"][b])
	if sum > int(one["lc_us"]):
		bad.append("块合计超过候选连边")
	for r in one["rings"]:
		var x: Dictionary = one["rings"][r]
		var o := 0
		for k in G.OUTCOMES:
			o += int(x["o:" + k])
		if o != int(x["links"]):
			bad.append("环 %s 结果合计不等于请求" % r)
		if int(x["cross_main"]) + int(x["cross_quad"]) + int(x["cross_reroute"]) != int(x["cross_calls"]):
			bad.append("环 %s 交叉查询角色合计不等于次数" % r)
		if int(x["got"]) > int(x["want"]) or int(x["got"]) > int(x["scan_slots"]) and int(r) > 1:
			bad.append("环 %s 候选多于想要或多于扫描" % r)
	return bad


static func run_align(t: TestCase) -> void:
	t.begin("对齐：两根 × 两档，原版、采样版、计数版、重放一致；计数自洽；计数版的数与采样版相同")
	var rows := X.measure(5301, 2)
	for sc: String in X.SCALES:
		for r: Dictionary in rows[sc]:
			var tag := "%s %d" % [sc, int(r["seed"])]
			t.eq(r["bad"], [], tag + " 对齐")
			var bad: Array = []
			var a: Array = r["tries"][0]
			var d: Array = r["detail"]
			t.eq([a.size(), d.size()], [int(r["attempts"]), int(r["attempts"])], tag + " 每次尝试一行")
			for i in a.size():
				bad.append_array(_consistent(a[i]))
				var ta := X.ring_total(a[i])
				var td := X.ring_total(d[i])
				for k in ["links", "cross_calls", "hits", "edges_scanned", "joins", "want", "got", "arcs", "radials"]:
					if int(ta[k]) != int(td[k]):
						bad.append("第 %d 次 %s 采样 %d / 计数 %d" % [i, k, int(ta[k]), int(td[k])])
				if int(td["edges_kind"]) > int(td["edges_scanned"]) or int(td["edges_rings"]) > int(td["edges_kind"]):
					bad.append("第 %d 次扫描层级不递减" % i)
			t.eq(bad, [], tag + " 计数自洽且两版相同")
	var first: Dictionary = (rows["large"][0]["detail"] as Array)[0]
	var tot := X.ring_total(first)
	t.check(int(tot["links"]) > 0 and int(tot["cross_calls"]) > 0 and int(tot["edges_scanned"]) > int(tot["edges_rings"]), "large 5301 首次：有请求、有交叉查询，环号筛掉了一部分")
	t.check(bool(first["reached_lc"]) and int(first["lc_us"]) > 0, "走到候选连边且有耗时")
	t.check(int(tot["idx_rebuild"]) > 0 and int(tot["idx_rebuild"]) <= int(tot["arcs"]) + int(tot["radials"]) + 1, "邻接索引重建：有，且不多于新加的边数 + 1（每加一条边至多失效一次）")
	var g := RingMapGenerator.new().generate(X.config("medium"), 5302)
	var rc := X.rebuild_cost(g, 20)
	t.check(int(rc["edges"]) == g.edges.size() and float(rc["per_us"]) > 0.0 and bool(g.get("_index_valid")), "直接量重建：边数对、耗时 > 0、量完索引仍有效")


static func run_focus(t: TestCase) -> void:
	t.begin("5377：两档逐次对齐；同根两次重放相同")
	for sc: String in X.SCALES:
		var cfg := X.config(sc)
		var a := X.run_replay(cfg, X.FOCUS)
		var b := X.run_replay(cfg, X.FOCUS)
		t.eq(str(a["per"]), str(b["per"]), sc + " 两次重放相同")
		var m := X.run_sampled(cfg, X.FOCUS)
		var d := X.run_sampled(cfg, X.FOCUS, true)
		t.eq(int((m["tries"] as Array)[0]["seed"]), MapGenerator.derive_seed(X.FOCUS, 0), sc + " 第 0 次种子按 derive_seed")
		t.eq(X.align(X.run_original(cfg, X.FOCUS), m, d, a), [], sc + " 5377 对齐")
