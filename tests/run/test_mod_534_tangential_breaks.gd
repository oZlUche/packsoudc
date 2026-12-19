extends RefCounted
## MOD-534：同环道路抽断与断连回补。独立账按边表、保护标记、概率与随机数状态先列抽中清单，再在副本上逐条断边、到不了就接回末尾，
## 对照宿主之后的边序、复原位置与随机数状态，并核各入口前后可达。

const K := preload("res://core/run/mod_534/mod534_keys.gd")
const B := preload("res://core/run/mod_534/mod534_bench.gd")


static func _case(t: TestCase, name: String, p: Dictionary) -> Dictionary:
	var b := B.small(p)
	var h := b.host()
	var o := b.own(h)
	t.eq([o.after, o.state], [h.after, h.s1], name + "：之后的边序与随机数状态 = 宿主")
	return {"b": b, "h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.small(B.preset("half"), {K.KEY: false})
	var h := b.host()
	t.eq(b.own(h), {}, "关：独立账不出明细")
	t.eq(B.small(B.preset("half")).host().after, h.after, "关明细不改变断边结果")


static func run_chance(t: TestCase) -> void:
	var r := _case(t, "概率 0", B.preset("p0"))
	t.eq([r.o.draws, r.o.doomed, r.h.after], [6, [], r.h.before], "6 条同环道路各抽一次，一条不中，边表不变")
	r = _case(t, "概率 1", B.preset("p1"))
	t.eq(r.o.doomed.size(), 6, "6 条全中")
	t.eq(r.o.log[0], [1, 2, "cut"], "1-2 先断：1 还能经 5 绕到 2")
	t.eq(r.o.log.slice(1).map(func(l): return l[2]), ["back", "back", "back", "back", "back"], "1-2 断后其余每条都成了唯一通道：逐条接回")
	t.eq(r.h.after.slice(0, 2), [[1, 5, "radial", false], [4, 8, "radial", false]], "接回的边依次挪到末尾，两条径向边排到最前")
	var seen := {}
	for s in range(1, 9):
		var rr := _case(t, "概率 0.5（种子 %d）" % s, B.preset("half", s))
		t.eq(rr.o.draws, 6, "种子 %d：每条都抽一次" % s)
		seen[str(rr.o.doomed)] = true
	t.check(seen.size() >= 3, "抽中清单随种子变 %d 种" % seen.size())


static func run_skip(t: TestCase) -> void:
	var r := _case(t, "受保护的边", B.preset("protected"))
	t.eq([r.o.draws, r.o.protected], [3, [[1, 2], [3, 4], [5, 6]]], "受保护的 3 条不抽，随机数只用 3 次")
	t.check(not r.o.doomed.has([1, 2]), "受保护的 1-2 不在清单里")
	r = _case(t, "径向边不参与", B.preset("radial_only"))
	t.eq([r.o.draws, r.o.doomed, r.h.s1 == r.h.s0], [0, [], true], "全是径向边：一次不抽，随机数不动")


static func run_restore(t: TestCase) -> void:
	var r := _case(t, "唯一通道", B.preset("bridge"))
	t.eq(r.o.log, [[4, 9, "back", 8, 8]], "4-9 是 9 唯一的路：断了 4 到不了 9，接回（本来就在末尾）")
	t.eq(r.h.after, r.h.before, "边表与原来一样")
	r = _case(t, "单拆 1-2", B.preset("pair_one"))
	t.eq(r.o.log, [[1, 2, "cut"]], "四边形里单拆 1-2：1 经 5、6 还到得了 2")
	var p := B.preset("pair_one")
	p.protected = [[1, 2]]
	r = _case(t, "单拆 5-6", p)
	t.eq(r.o.log, [[6, 5, "cut"]], "单拆 5-6 也通")
	r = _case(t, "连拆", B.preset("pair_two"))
	t.eq(r.o.log, [[1, 2, "cut"], [6, 5, "back", 2, 2]], "两条一起抽：先断 1-2，再断 6-5 时 6 到不了 5，接回到末尾")
	t.eq(r.h.after, [[2, 6, "radial", false], [5, 1, "radial", false], [6, 5, "tangential", false]], "6-5 从第 3 位挪到最后")
	t.eq(r.o.entries, [{"entry": 1, "before": 4, "after": 4, "goals_before": true, "goals_after": true}], "入口 1 前后都到得了 4 个点")


static func run_oneway(t: TestCase) -> void:
	var r := _case(t, "单向替代路径", B.preset("oneway"))
	t.eq(r.o.log, [[1, 2, "cut"]], "1 经 3 顺着单向路到得了 2：删掉 1-2")
	t.eq(r.o.one_way, [[1, 2]], "只看起点到终点：2 从此回不到 1")
	t.eq(r.o.entries, [{"entry": 2, "before": 3, "after": 1, "goals_before": true, "goals_after": false}], "入口 2 断后只剩自己，到不了终点 1")


static func run_real(t: TestCase) -> void:
	for a in [[52, 5], [1, 7], [3, 4], [9, 6], [5, 8]]:
		var b := B.real_map(a[0], a[1])
		var h := b.host()
		var name := "实图种子 %d（%d 环）" % [a[0], a[1]]
		t.check(h.built, name + "：生成成功")
		var o := b.own(h)
		t.eq([o.after, o.state], [h.after, h.s1], name + "：边序与随机数状态 = 宿主")
		t.eq(o.draws, h.before.filter(func(e): return e[2] == "tangential").size() - o.protected.size(), name + "：抽的次数 = 同环道路数 − 受保护数")
		t.check(o.entries.all(func(x): return x.after == x.before and x.goals_after), name + "：各入口前后能到的点数不变、都到得了终点")
		t.check(b.graph.edges.all(func(e): return not e.directed), name + "：没有单向路")
		var b2 := B.real_map(a[0], a[1])
		var h2 := b2.host()
		t.eq(b2.own(h2).log, o.log, name + "：两轮隔离重放一致")
	var b52 := B.real_map(52, 5)
	var o52 := b52.own(b52.host())
	t.eq(o52.log.filter(func(l): return l[2] == "back"), [[9, 1, "back", 63, 63]], "种子 52：9-1 断后到不了，接回（原位就是最后一条）")
	var b1 := B.real_map(1, 7)
	var o1 := b1.own(b1.host())
	t.eq(o1.log.filter(func(l): return l[2] == "back"), [[49, 39, "back", 133, 56]], "7 环种子 1：49-39 从第 56 位挪到最后（133）")
