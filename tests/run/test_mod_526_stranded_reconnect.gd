extends RefCounted
## MOD-526：环图孤点收留与断开分量回接。真实生成器（sample(5)）在收留前造情形，宿主记录版与独立账逐个、逐轮对照，再看最终校验。

const K := preload("res://core/run/mod_526/mod526_keys.gd")
const B := preload("res://core/run/mod_526/mod526_bench.gd")


static func _case(t: TestCase, name: String, kind: String, s: int, k: int = 0) -> Dictionary:
	var b := B.make(kind, s, k)
	var h := b.host()
	var o := b.own()
	t.check(h.built and not h.touched.has("none"), name + "：造出图且情形成立 %s" % JSON.stringify(h.touched))
	t.eq([o.mismatch, o.left_attempts], [[], 0], name + "：宿主每次连边尝试的次序、起点与目标 = 独立账")
	t.eq(o.edges, b.gen.post.edges, name + "：两步之后的边 = 独立账")
	t.eq([o.zone, o.members], [b.gen.post.zone, b.gen.post.members], name + "：节点归属与各区成员 = 独立账")
	t.eq(o.reach_core, h.reach_core, name + "：从核心可达 = 独立账")
	return {"b": b, "h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.make("none", 1, 0, {K.KEY: false})
	b.host()
	t.eq(b.own(), {}, "关：独立账不出明细")


static func run_natural(t: TestCase) -> void:
	for s in [1, 2]:
		var b := B.make("none", s)
		var h := b.host()
		var o := b.own()
		t.eq([h.attempts, o.start, o.rounds.size(), h.fails], [[], {"lone": [], "islands": []}, 1, {}], "种子 %d 不动：没有孤点和岛，两步都不加边，校验通过" % s)


static func run_strand(t: TestCase) -> void:
	var r := _case(t, "无邻边孤点", "strand", 1)
	t.eq(r.o.start, {"lone": [2], "islands": []}, "开始：2 是无邻边孤点")
	t.eq(r.o.rescue, [{"node": 2, "tried": [[1, true]], "join": -1, "full": [], "edges": 1}], "收留：连区外近邻 1，一次成")
	t.eq([r.o.end, r.h.fails], [{"lone": [], "islands": []}, {}], "结束：全可达，校验通过")


static func run_cross_then_next(t: TestCase) -> void:
	var r := _case(t, "交叉阻断后次选", "join", 4, 1)
	t.eq(r.o.rescue[0].tried, [[10, false], [19, true]], "区外近邻 10 连不上（会交叉），转而划进近旁的区、连 19")
	t.eq(r.o.rescue[0].join, 1, "划进第 1 区")
	t.eq(r.h.attempts.map(func(a): return [a.p, a.t, a.added]), [[11, 10, []], [11, 19, ["11:19"]]], "宿主：第一次没加边，第二次加 11:19")
	t.eq(r.h.fails, {}, "校验通过")


static func run_full(t: TestCase) -> void:
	var r := _case(t, "近邻区已满", "full", 2)
	t.eq(r.o.rescue, [{"node": 22, "tried": [], "join": -1, "full": [[1, 8], [1, 8], [1, 8], [1, 8], [1, 8]], "edges": 0}], "区外近邻都划进了第 1 区、规模 8 = 上限：5 个区内近邻都因满员跳过")
	t.eq(r.o.end.lone, [22], "结束：22 仍是孤点")
	t.check(r.h.fails.has(&"isolated") and r.h.fails.has(&"reachable"), "最终校验拦下：孤点与不可达 %s" % str(r.h.fails))
	r = _case(t, "近邻区还差一个", "join", 2)
	t.eq([r.o.rescue[0].join, r.o.rescue[0].tried], [1, [[29, true]]], "上限 9：划进第 1 区、连 29")
	t.check(not r.h.fails.has(&"isolated") and not r.h.fails.has(&"reachable"), "孤点与可达都过 %s" % str(r.h.fails))
	r = _case(t, "近邻划走但仍有入口点", "full", 1)
	t.eq(r.o.rescue[0].tried, [[7, true]], "出生点 7 留在区外：直接连它，不看容量")


static func run_islands(t: TestCase) -> void:
	var r := _case(t, "两点一组的岛", "pair", 1)
	t.eq(r.o.start, {"lone": [], "islands": [[2, 3]]}, "开始：岛 [2, 3]（有边，不算孤点，收留不管）")
	t.eq(r.o.rescue, [], "收留一个都不碰")
	t.eq(r.o.rounds.map(func(x): return [x.reached, x.lost, x.linked]), [[35, [2, 3], [2, 1]], [37, [], []]], "回接：第 1 轮连 2:1，第 2 轮全可达")
	r = _case(t, "两组岛", "two", 1)
	t.eq(r.o.rounds.map(func(x): return [x.lost, x.linked]), [[[2, 3, 5, 6], [2, 1]], [[5, 6], [5, 4]], [[], []]], "多轮：每轮只接一个点，3 轮全通")
	t.eq(r.h.fails, {}, "校验通过")
	r = _case(t, "回接凑成四岔", "pair", 1, 1)
	var q: Array = r.h.attempts.filter(func(a): return a.phase == "reconnect")
	t.eq(q.map(func(a): return a.added.size()), [4], "回接那一次让路凑四岔：一次加 4 条边")


static func run_cut(t: TestCase) -> void:
	for s in [1, 2]:
		var r := _case(t, "整片区断开（种子 %d）" % s, "cut", s)
		t.eq(r.o.end.islands, [r.h.touched.members], "整片区成岛，仍断开")
		t.eq(r.o.rounds.size(), 1, "回接一轮也没有：可达近邻都在区外（跨区候选不接）")
		t.eq(r.o.rounds[0].tried, [], "没有任何尝试")
		t.check(r.h.fails.has(&"reachable"), "最终校验拦下：不可达 %s" % str(r.h.fails))
		t.eq(r.h.reach_entries, r.h.reach_core, "出生点可达 = 核心可达")
