extends RefCounted
## MOD-545：相邻两条路线进入撤离带的首点各自到各出口的步数，共同出口的额外步数（两侧增量取较大值，保留并列），
## 标注缺口与实际可达分开；独立 BFS 之后用原导航逐步验证。构造图覆盖各情形，实图用真实 generate。

const K := preload("res://core/run/mod_545/mod545_keys.gd")
const D := preload("res://core/run/mod_545/mod545_detour.gd")
const H := preload("res://core/run/mod_545/mod545_hand.gd")


static func _hand(t: TestCase, name: String) -> Dictionary:
	var m := H.build(name)
	var r := D.read(m.graph, m.band)
	t.eq(r.check.service, "ok", name + "：原导航在")
	t.eq(r.check.bad, [], name + "：路径逐步在 available_moves 里、edge_for_step 有路，步数 = distance_map")
	t.check(r.unchanged, name + "：读完图不变")
	return r


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var m := H.build("own_each")
	var before := var_to_str(m.graph.to_dict())
	t.eq(D.read(m.graph, m.band, {K.KEY: false}), {"own": "off", "why": "set"}, "关：不出明细")
	t.eq(D.read(m.graph, m.band, {K.KEY: 2}), {"own": "off", "why": "bad_value"}, "坏值：不出明细")
	t.eq(var_to_str(m.graph.to_dict()), before, "关闭不动图")


static func run_hand(t: TestCase) -> void:
	var p: Dictionary = _hand(t, "shared").pairs[0]
	t.eq([p.best, p.extra, p.label, p.label_gap, p.reach_gap], [[12], 0, [12], false, false], "确有共用口：标注与实际都在，额外 0 步")
	p = _hand(t, "own_each").pairs[0]
	t.eq([p.near_a.ids, p.near_b.ids], [[13], [23]], "各自最近不同")
	t.eq([p.best, p.extra], [[13, 23], 2], "相同增量：两个出口都要多走 2 步，并列保留")
	t.eq([p.label_gap, p.reach_gap], [true, false], "标注缺口，但实际可达")
	p = _hand(t, "no_common").pairs[0]
	t.eq([p.common, p.extra, p.reason], [[], -1, "no_common"], "各自能到、无共同可达口")
	var r := _hand(t, "oneway")
	p = r.pairs[0]
	t.eq([p.best, p.extra, p.common[0].inc_a, p.common[0].inc_b], [[13], 1, 0, 1], "单向路：B 能顺着 22 → 13 到 A 的口，A 到不了 23")
	t.check(not (r.routes[0].to as Dictionary).has(23), "A 侧不逆着单向路走")
	r = _hand(t, "cross_band")
	p = r.pairs[0]
	t.eq([p.best, p.extra], [[13, 23], 2], "跨带绕行：经环 3 的 30 比带内 4 步近")
	t.eq(r.routes[0].to[23].cross_band, [30], "路径列出带外的点")
	p = _hand(t, "no_band_point").pairs[0]
	t.eq([p.first, p.reason], [[11, -1], "no_band_point"], "B 路线没有进入撤离带的点")
	p = _hand(t, "no_extract").pairs[0]
	t.eq(p.reason, "no_extract", "图上没有撤离点")


static func run_missing_service(t: TestCase) -> void:
	var m := H.build("own_each")
	var r := D.read(m.graph, m.band, {}, "res://core/map/no_such_navigator.gd")
	t.eq(r.check, {"service": "missing", "path": "res://core/map/no_such_navigator.gd"}, "缺原导航：明说缺服务，不验证")
	t.eq(r.pairs, D.read(m.graph, m.band).pairs, "缺服务不改独立账")


static func run_real(t: TestCase) -> void:
	var m := D.real_map(4, 5)
	t.check(m.graph != null, "5 环种子 4 成图")
	t.eq(m.band, [3], "撤离带 = 第 3 环")
	var r := D.read(m.graph, m.band)
	t.eq(r.check.bad, [], "实图：全部路径由原导航逐步验证")
	t.check(r.unchanged, "实图读完不变")
	var by := {}
	for p in r.pairs:
		by[str(p.pair)] = p
	t.eq([by["[0, 1]"].label, by["[0, 1]"].best, by["[0, 1]"].extra], [[25], [25], 0], "确有共用口的实图：标注 25 就是最省的共同出口")
	t.eq([by["[1, 2]"].label_gap, by["[1, 2]"].reach_gap, by["[1, 2]"].best, by["[1, 2]"].extra], [true, false, [25], 0], "标注缺口但实际同走 25，额外 0 步")
	t.eq(r.routes[0].to[22].cross_band, [29], "路线 0 去 22 要经带外 29")
	var again := D.read(D.real_map(4, 5).graph, m.band)
	t.eq(JSON.stringify(again), JSON.stringify(r), "两轮隔离重放一致")
	var g2: MapGraph = D.real_map(4, 5).graph
	D.read(g2, m.band, {K.KEY: false})
	t.eq(var_to_str(g2.to_dict()), var_to_str(m.graph.to_dict()), "关闭明细与开启时原图相同")
