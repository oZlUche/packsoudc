## MOD-506：生成图公共校验与多入口覆盖（样本图只在内存里；不做逐入口过关与生成重试）
extends RefCounted

const M := preload("res://core/run/mod_506/mod506_common_check.gd")


static func _by(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[r.label] = r
	return out


static func run_all_match(t: TestCase) -> void:
	t.begin("MOD-506 · 每个样本的规则名、条数、漏点样例与可达集合都与独立一致")
	var rows := M.samples()
	t.eq(rows.size(), 17, "17 个样本")
	for r in rows:
		t.check(r.match, "%s：规则 %s 条数 %s" % [r.label, str(r.rules), str(r.tally)])


static func run_early_return(t: TestCase) -> void:
	t.begin("MOD-506 · 提前返回：null、空图、没有出生点")
	var s := _by(M.samples())
	t.eq(s["null 图"].rules, ["build"], "null：只报 build")
	t.eq(s["空图"].rules, ["nodes"], "空图：只报 nodes")
	t.eq(s["没有出生点（提前返回）"].rules, ["entries"], "没有出生点：不再报可达")
	t.eq(s["只有失效入口 7"].rules, ["entries", "reachable", "goal_reachable"], "只有失效入口：不提前返回，可达与终点连带报")


static func run_construct_vs_inject(t: TestCase) -> void:
	t.begin("MOD-506 · 构造时被拦与直接注入；重复入口；自环")
	var s := _by(M.samples())
	var built: Dictionary = s["构造时被拦：悬空边 3-9 与自环 2-2"]
	t.check(built.ok and built.refused == ["3-9", "2-2"], "构造接口拦下两条，校验通过")
	var inj: Dictionary = s["直接注入：悬空边 3-9 与自环 2-2"]
	t.eq(inj.tally, {"edge_ends": 1}, "直接注入：只报悬空边，自环不报")
	t.eq(inj.ghosts, [9], "reachable_from 顺着悬空边把不存在的 9 也收进可达")
	t.eq(s["重复入口 1、失效入口 7"].tally, {"entries": 1}, "重复入口不报，只报失效的 7")


static func run_coverage(t: TestCase) -> void:
	t.begin("MOD-506 · 多入口可达并集、反向单行、孤点、合法死路、漏点样例")
	var s := _by(M.samples())
	t.check(s["两个入口各达半图"].ok and s["两个入口各达半图"].reach == [1, 2, 3, 4, 5, 6], "两个入口各达半图：并集全图，通过")
	t.eq(s["只留一个入口：另半图到不了"].tally, {"reachable": 1, "goal_reachable": 1}, "只留一个入口：另半图漏")
	t.eq(s["反向单行 3→2"].reach, [1, 2], "反向单行：到不了 3、4")
	t.check(s["合法死路（5 只连 2）"].ok, "只连一条边的死路合法")
	t.eq(s["孤点 4"].tally, {"isolated": 1, "reachable": 1}, "孤点同时算孤立与走不到")
	t.eq(s["漏终点"].rules, ["goals"], "漏终点：goals")
	var big: Dictionary = s["漏 8 个点（样例只列前 5）"]
	t.eq(big.tally, {"isolated": 8, "reachable": 1, "goal_reachable": 1}, "孤点逐个报，漏点合成一条")
	t.check(big.sample.contains("8 个") and big.sample.contains("[3, 4, 5, 6, 7]"), "漏点样例只列前 5：" + big.sample)
