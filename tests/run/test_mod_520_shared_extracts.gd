extends RefCounted
## MOD-520：相邻路线的共用撤离点与最少数量。手搭小环图（3 环，撤离环间 = 第 2 环），宿主整段、宿主逐步与独立账三方对照。

const K := preload("res://core/run/mod_520/mod520_keys.gd")
const B := preload("res://core/run/mod_520/mod520_bench.gd")


static func _case(t: TestCase, name: String, p: Dictionary, whole: bool = true) -> Dictionary:
	var b := B.make(p)
	var hs := b.host_steps()
	var o := b.own()
	t.eq(hs, B.trim(o), name + "：宿主逐步（每对的候选、距离、挑点、兜底）= 独立账")
	var h := {}
	if whole:
		h = b.host()
		var f: Dictionary = hs.final
		t.eq([h.extracts, h.locked, h.in_band], [f.extracts, f.locked, f.in_band], name + "：宿主整段的出口、锁定、环间数 = 逐步终态 %s" % str(f))
	return {"hs": hs, "o": o, "h": h}


static func _pair(steps: Array, i: int, j: int) -> Dictionary:
	for st in steps:
		if st.pair is Array and int(st.pair[0]) == i and int(st.pair[1]) == j:
			return st
	return {}


## 两路共用一个已在环间的出口（锁定）：这一对跳过，兜底补一个
static func p_share() -> Dictionary:
	return {"rings": 3, "gap": 2, "seed": 5, "fixed": [2],
		"nodes": [[1, 1, "battle"], [2, 2, "extract"], [3, 3, "battle"], [4, 1, "battle"], [5, 3, "battle"], [6, 2, "battle"], [7, 2, "battle"], [8, 2, "battle"]],
		"edges": [[1, 2], [2, 3], [4, 2], [2, 5], [3, 6], [6, 7], [7, 8], [5, 8]],
		"routes": [[1, 2, 3], [4, 2, 5]]}


## 三条路线：0/1 合流点、1/2 换乘直连、2/0 换乘弧（环首尾一对）
static func p_ring3(seed_: int = 3) -> Dictionary:
	return {"rings": 3, "gap": 3, "seed": seed_,
		"nodes": [[1, 1, "battle"], [2, 2, "battle"], [3, 1, "battle"], [4, 2, "battle"], [5, 2, "battle"], [6, 1, "battle"], [7, 2, "battle"], [8, 2, "battle"], [9, 2, "battle"], [10, 3, "battle"]],
		"edges": [[1, 2], [3, 2], [3, 4], [4, 5], [6, 5], [6, 7], [7, 8], [8, 9], [9, 1], [2, 10], [5, 10], [8, 10]],
		"routes": [[1, 2, 10], [3, 2, 4], [6, 5, 7]],
		"links": [[4, 5, 1, 2]],
		"arcs": [{"routes": [2, 0], "node_ids": [8, 9]}]}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(B.make(p_share(), {K.KEY: false}).own(), {}, "关：独立账不出明细")


static func run_share(t: TestCase) -> void:
	var r := _case(t, "共用已有出口", p_share())
	var st := _pair(r.hs.steps, 0, 1)
	t.eq(st.act, "has", "这一对已有共用出口：跳过，不算候选")
	t.eq(r.hs.steps.size(), 2, "再兜底一步")
	t.eq([r.h.added, r.h.in_band], [1, 2], "实际新增 1，环间凑够 2")
	var fill: Dictionary = r.hs.steps[1]
	t.eq(fill.cands, [6, 7, 8], "兜底候选 = 环间离出口够远的点（不论路线）")
	t.eq(fill.dist, {6: 2, 7: 3, 8: 2}, "最近出口距离")
	t.eq(fill.pick, 7, "挑最远的 7")
	t.check(r.h.locked.has(7) and r.h.locked.has(2), "新放的与原有的都锁定")


static func run_ring3(t: TestCase) -> void:
	var r := _case(t, "三路环首尾", p_ring3())
	var steps: Array = r.hs.steps
	t.eq(steps.size(), 3, "三对，不兜底")
	t.eq(steps.map(func(x): return x.pair), [[1, 2], [2, 0], [0, 1]], "种子 3 的次序：1/2、2/0、0/1")
	t.eq([_pair(steps, 1, 2).cands, _pair(steps, 1, 2).pick], [[4, 5], 5], "1/2：换乘直连两端 4、5，都还没有出口（距离 1<<20），平手挑 5")
	t.eq([_pair(steps, 2, 0).cands, _pair(steps, 2, 0).dist], [[9], {9: 3}], "2/0：换乘弧上 8 离 5 只 2 步，只剩 9（刚好 3 步）")
	t.eq(_pair(steps, 0, 1).act, "none", "0/1：合流点 2 离 5 只 2 步，轮到它时已放不下")
	var s12 := _pair(steps, 1, 2)
	t.check(s12.act == "put" or s12.act == "none", "1/2：换乘直连两端 %s" % str(s12.cands))
	var s20 := _pair(steps, 2, 0)
	t.check(not s20.is_empty(), "环首尾一对 [2, 0] 也在")
	t.check((s20.cands as Array).all(func(x): return [8, 9].has(int(x))), "2/0：候选只来自换乘弧 %s" % str(s20.cands))
	t.eq(r.h.added, r.h.extracts.size(), "全部新增")
	var seen := {}
	for s in [1, 2, 3, 4, 5, 6, 7, 8]:
		var rr := _case(t, "三路环首尾种子 %d" % s, p_ring3(s))
		seen[str(rr.h.extracts)] = true
	t.check(seen.size() >= 2, "换种子：打乱次序改变结果 %s" % str(seen.keys()))


static func run_one_side(t: TestCase) -> void:
	var p := {"rings": 3, "gap": 2, "seed": 1,
		"nodes": [[1, 1, "battle"], [2, 2, "battle"], [3, 1, "battle"], [4, 2, "battle"], [5, 3, "battle"]],
		"edges": [[1, 2], [3, 4], [2, 4], [2, 5], [4, 5]],
		"routes": [[1, 2, 5], [3, 4, 5]]}
	var r := _case(t, "只连一侧", p)
	var st := _pair(r.hs.steps, 0, 1)
	t.eq([st.act, st.cands], ["none", []], "相邻但没登记换乘：2、4 各只在一侧，共用池里只有第 3 环的 5，不算")
	t.eq(r.hs.steps.map(func(x): return x.act), ["none", "put", "none"], "兜底补一个（2、4 平手）后没有够远的了")
	t.eq(r.h.in_band, 1, "环间只有 1 个，少于 2，静默返回")
	p.links = [[2, 4, 0, 1]]
	r = _case(t, "登记换乘直连", p)
	t.eq(_pair(r.hs.steps, 0, 1).cands, [2, 4], "登记后两端都进候选")
	t.eq(r.h.in_band, 1, "两端相邻（间距 2 放不下第二个）")


static func run_gap(t: TestCase) -> void:
	# 已有出口 1（锁定，不在任何路线上）；共用点 4 离它 3 步、3 离它 2 步
	var p := {"rings": 3, "gap": 3, "seed": 2, "fixed": [1],
		"nodes": [[1, 2, "extract"], [2, 2, "battle"], [3, 2, "battle"], [4, 2, "battle"], [5, 1, "battle"], [6, 1, "battle"]],
		"edges": [[1, 2], [2, 3], [3, 4], [5, 3], [6, 4], [5, 4]],
		"routes": [[5, 3], [6, 4]],
		"arcs": [{"routes": [0, 1], "node_ids": [3, 4]}]}
	var r := _case(t, "刚好达到间距", p)
	var st := _pair(r.hs.steps, 0, 1)
	t.eq(st.cands, [4], "离出口 2 步的 3 不行、刚好 3 步的 4 可以")
	t.eq([st.dist, st.pick], [{4: 3}, 4], "距离 3，放 4")
	p.gap = 4
	r = _case(t, "间距再加 1", p)
	t.eq(_pair(r.hs.steps, 0, 1).act, "none", "间距 4：都不够远")
	t.eq(r.h.in_band, 1, "兜底也找不到：环间 1 个")
	p.gap = 1
	r = _case(t, "间距 1", p)
	t.eq(_pair(r.hs.steps, 0, 1).cands, [3, 4], "间距 ≤ 1：不查距离")


static func run_tie(t: TestCase) -> void:
	var picks := {}
	for s in range(1, 13):
		var p := {"rings": 3, "gap": 2, "seed": s, "fixed": [1],
			"nodes": [[1, 2, "extract"], [2, 2, "battle"], [3, 2, "battle"], [4, 1, "battle"], [5, 1, "battle"], [6, 3, "battle"]],
			"edges": [[1, 6], [6, 2], [6, 3], [4, 2], [5, 3], [4, 3]],
			"routes": [[4, 2], [5, 3]],
			"arcs": [{"routes": [0, 1], "node_ids": [2, 3]}]}
		var b := B.make(p)
		var o := b.own()
		var st := _pair(o.steps, 0, 1)
		t.eq([st.dist, st.ties], [{2: 2, 3: 2}, [2, 3]], "种子 %d：等距两个" % s)
		var r := _case(t, "等距种子 %d" % s, p)
		picks[int(_pair(r.hs.steps, 0, 1).pick)] = true
	t.eq(picks.keys().size(), 2, "等距候选：换种子两个都会被挑到")


static func run_empty(t: TestCase) -> void:
	var base := {"rings": 3, "gap": 2, "seed": 4, "fixed": [3],
		"nodes": [[1, 1, "battle"], [2, 2, "rest"], [3, 2, "battle"], [4, 2, "battle", 1], [5, 2, "elite"], [6, 3, "battle"]],
		"edges": [[1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [1, 6]],
		"routes": [[1, 2, 3, 6], [1, 4, 5, 6]]}
	var r := _case(t, "空带（休息区、锁定、高危区、精英）", base)
	t.eq(r.hs.steps.map(func(s): return s.act), ["none", "none"], "这一对与兜底都没有候选")
	t.eq([r.h.added, r.h.in_band], [0, 0], "环间 0 个，静默返回")
	var p2 := base.duplicate(true)
	p2.bands = 2
	r = _case(t, "规模撤离带数 ≠ 1", p2)
	t.eq([r.hs.steps, r.h.band, r.h.added], [[], [], 0], "撤离环间为空：直接返回")
	var p3 := base.duplicate(true)
	p3.nodes = [[1, 1, "battle"], [2, 2, "battle"], [3, 2, "battle"], [6, 3, "battle"], [7, 2, "battle"]]
	p3.edges = [[1, 2], [2, 3], [3, 6], [1, 6]]
	p3.routes = [[1, 2, 3, 6], [1, 6]]
	p3.fixed = []
	r = _case(t, "孤点", p3)
	var fill: Array = r.hs.steps.filter(func(s): return s.pair is String)
	t.check(fill.size() >= 1 and (fill[0].dist as Dictionary).values().has(1 << 20), "兜底：没有出口或到不了的点距离 = 1<<20 %s" % str(fill))


static func run_unlocked(t: TestCase) -> void:
	# 环间唯一的点本身是没锁定的出口：兜底挑中它只是锁上，数不涨
	var p := {"rings": 3, "gap": 2, "seed": 1,
		"nodes": [[1, 1, "battle"], [2, 2, "extract"], [3, 3, "battle"]],
		"edges": [[1, 2], [2, 3]],
		"routes": [[1, 2, 3]]}
	var r := _case(t, "未锁定的已有出口", p)
	t.eq(r.hs.steps.map(func(x): return [x.act, x.get("pick", -1)]), [["put", 2], ["none", -1]], "兜底第一步挑中已有的 2（距离 0）、第二步没有候选")
	t.eq([r.h.added, r.h.locked, r.h.in_band], [0, [2], 1], "实际新增 0：只是把 2 锁上，环间仍 1 个")
