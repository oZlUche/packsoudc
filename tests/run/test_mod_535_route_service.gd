extends RefCounted
## MOD-535：出口与休整点从初排到最终成图的去留。构造图只跑列出的几步，实图以同一图、同一随机数状态重跑 assign；
## 独立账逐步求路线补给步数、出口、相邻路线共用撤离点与整图该报的校验项，对照宿主校验。

const K := preload("res://core/run/mod_535/mod535_keys.gd")
const B := preload("res://core/run/mod_535/mod535_bench.gd")


static func _case(t: TestCase, name: String, p: Dictionary) -> Dictionary:
	var b := B.small(p)
	var h := b.host()
	var o := b.own(h)
	t.eq(o.final.expect, B.host_codes(h.fails), name + "：独立账推出的校验项 = 宿主校验 %s" % str(h.fails))
	t.eq(h.final, h.snaps[-1].types, name + "：最后一张表 = 最终类型")
	return {"b": b, "h": h, "o": o}


static func _lost(o: Dictionary) -> Array:
	return o.placed.filter(func(x): return x.lost != null).map(func(x): return [x.id, x.type, x.lost])


static func _pref(o: Dictionary, kind: String) -> Array:
	return o.pref.filter(func(x): return x[0] == kind)


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.small(B.preset("shared_ok"), {K.KEY: false})
	var h := b.host()
	t.eq(b.own(h), {}, "关：独立账不出明细")
	var b2 := B.small(B.preset("shared_ok"))
	t.eq(b2.host().final, h.final, "关明细不改变宿主结果")


static func run_shared(t: TestCase) -> void:
	var r := _case(t, "共用处可放", B.preset("shared_ok"))
	t.eq(r.h.fails, {}, "校验放行")
	t.check(not (r.o.final.pairs[0].shared as Array).is_empty(), "两条路线的共用处（3 或 7）放了撤离点 %s" % str(r.o.final.pairs))
	t.eq([r.o.first.stage, r.o.first.what[0]], ["extracts", ["expect", ["extract_band"], []]], "第一次改变结论的是撤离点这一步")
	r = _case(t, "共用处缺口", B.preset("shared_missing"))
	t.eq([r.h.fails, r.o.final.in_band], [{}, 2], "共用处 3、7 都是锁定的休息点：兜底放了 2 个，总数够，校验放行")
	t.eq(_pref(r.o, "pair_no_shared"), [["pair_no_shared", [0, 1]]], "反例：放行但相邻两条路线没有共用撤离点")
	t.eq(r.o.first.nodes, [9, 11], "结论在撤离点这一步改变，改的是 9、11（都不在共用处）")
	var seen := {}
	for s in range(1, 7):
		var p := B.preset("shared_missing", s)
		var rr := _case(t, "共用处缺口（种子 %d）" % s, p)
		t.eq([rr.h.fails, rr.o.final.in_band], [{}, 2], "种子 %d：总数 2、放行" % s)
		seen[str(rr.o.first.nodes)] = true
	t.check(seen.size() >= 2, "兜底挑点随种子变 %s" % str(seen.keys()))


static func run_retype(t: TestCase) -> void:
	var r := _case(t, "休息点改型仍达标", B.preset("retype_ok"))
	t.eq(_lost(r.o), [[7, "rest", ["adjacency", "battle"]]], "相邻两个休息点：禁止相邻这一步把 7 改成战斗")
	t.eq(r.h.fails, {}, "12 还在，覆盖仍达标，校验放行")
	t.eq([r.o.first.stage, r.o.first.nodes, r.o.first.what], ["adjacency", [7], [["route", 1, [["rest", true, true], false, false], [["rest", true, false], false, false]]]],
		"反例：整图结论不变，但路线 1 沿路往前从此到不了休息点（12 在路线外）")
	r = _case(t, "休息点改型不达标", B.preset("retype_fail"))
	t.eq(_lost(r.o), [[7, "rest", ["adjacency", "battle"]]], "同样改掉 7")
	t.eq(r.h.fails, {&"coverage": 1}, "覆盖不达标，最终校验拦下")
	t.eq([r.o.first.stage, r.o.first.nodes, r.o.first.what[0]], ["adjacency", [7], ["expect", [], ["coverage"]]], "首个改变结论的阶段与节点：禁止相邻这一步、节点 7")
	t.eq(r.o.final.routes[1].reach.rest, 3, "路线 1 最远的点离休息点 3 步（上限 2）")


static func run_danger(t: TestCase) -> void:
	var r := _case(t, "危险阈值之上", B.preset("danger_hi"))
	t.eq([r.h.fails, r.o.final.routes[1].dir.rest], [{}, 2], "13 危险 2：不算覆盖，沿路往前也不算；放行")
	r = _case(t, "危险阈值之下", B.preset("danger_lo"))
	t.eq(r.h.fails, {&"coverage": 1}, "13 危险 1：离休息点 3 步，覆盖不达标")
	t.eq(_pref(r.o, "route_dir"), [["route_dir", 1, "rest", 3]], "路线 1 从 13 沿路往前 3 步才到休息点 7")
	r = _case(t, "高危点是休息点", B.preset("danger_rest"))
	t.eq(r.h.fails, {&"haven": 1}, "危险 2 的点放休息点：校验报高危区喘气处")


static func run_no_supply(t: TestCase) -> void:
	var r := _case(t, "无可达补给", B.preset("no_supply"))
	t.eq([r.o.final.routes[0].reach.rest, r.o.final.routes[0].dir.rest], [B.INF, B.INF], "一个休息点都没有：不分方向与沿路都到不了")
	t.check(r.h.text.contains("到不了"), "覆盖这一步全是锁定点放不下，静默结束；校验报到不了 %s" % r.h.text)
	t.eq(r.o.turns, [], "覆盖这一步什么也没改")
	r = _case(t, "补给只在路线外", B.preset("off_route"))
	t.eq(r.h.fails, {}, "休息点 9 在两条路线之外，不分方向都在 2 步内：放行")
	t.eq(_pref(r.o, "route_dir").size(), 2, "反例：两条路线沿路一个休息点都没有 %s" % str(r.o.pref))


static func run_real(t: TestCase) -> void:
	for a in [[4, 5], [30, 5], [3, 5], [9, 7], [2, 4]]:
		var b := B.real_map(a[0], a[1])
		var h := b.host()
		var name := "实图种子 %d（%d 环）" % [a[0], a[1]]
		t.check(h.built, name + "：生成成功")
		t.check(h.same, name + "：同图同随机数状态重跑 assign，最终类型与路线分 = 真实生成")
		t.check(b.graph.edges.all(func(e): return not e.directed), name + "：没有单向路（不分方向的步数 = 校验的步数）")
		var o := b.own(h)
		t.eq(o.final.expect, B.host_codes(h.fails), name + "：独立账推出的校验项 = 宿主类型校验")
		t.eq(_lost(o), [], name + "：放下的出口与喘气处后续都没被改走")
		t.eq(o.first.stage, "ends", name + "：结论第一次改变在路线尽头定出口这一步")
		var b2 := B.real_map(a[0], a[1])
		var h2 := b2.host()
		t.eq([h2.final, b2.own(h2).turns], [h.final, o.turns], name + "：两轮隔离重放一致")
	var b4 := B.real_map(4, 5)
	var h4 := b4.host()
	var o4 := b4.own(h4)
	t.eq([h4.gen_fails, _pref(o4, "pair_no_shared")], [{}, [["pair_no_shared", [1, 2]]]], "天然反例种子 4：整图放行，路线 1、2 没有共用撤离点")
	var b30 := B.real_map(30, 5)
	var h30 := b30.host()
	var o30 := b30.own(h30)
	t.eq([o30.final.in_band, o30.final.pairs.map(func(p): return p.shared)], [1, [[22], [22], [22]]], "种子 30：三对路线共用同一个出口 22，兜底找不到第二个")
	t.eq([h30.fails, h30.gen_fails], [{&"extract_band": 1}, {&"extract_band": 1}], "撤离环间只 1 个：类型校验与整图校验都拒图")
	var b3 := B.real_map(3, 5)
	var h3 := b3.host()
	t.eq([h3.fails, h3.gen_fails], [{}, {&"zone_missing": 1}], "种子 3：类型校验放行，整图因高危区缺数拒图（与本卡无关的码）")
