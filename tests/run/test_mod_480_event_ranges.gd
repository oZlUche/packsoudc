extends RefCounted
## MOD-480：多段事件条件的行动点、段位和侵蚀深度。真实 NodeEvents（option_state / 副本 choose）+ 各条 check，对照独立判定。

const K := preload("res://core/run/mod_480/mod480_keys.gd")
const A := preload("res://core/run/mod_480/mod480_axes.gd")
const B := preload("res://core/run/mod_480/mod480_bench.gd")

const BASE := {"steps": 5, "bracket": 2, "band": 1, "eroded": 3}     # 深度 2


static func _f(over: Dictionary) -> Dictionary:
	var f := BASE.duplicate()
	f.merge(over, true)
	return f


## 单轴一行：宿主每条 check 与 option_state 对照独立判定
static func _same(t: TestCase, label: String, facts: Dictionary, specs: Array, want_ok: bool) -> Dictionary:
	var b := B.make(facts, specs)
	var h := b.host()
	var o := b.own()
	t.eq([h.checks, h.ok, h.why], [o.checks, o.ok, o.why], label + "：宿主与独立判定一致")
	t.eq(h.ok, want_ok, label + "：可选 = %s" % str(want_ok))
	return {"host": h, "own": o, "bench": b}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 2}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 现值三项：步数、段位钩子、当前节点深度
static func run_values(t: TestCase) -> void:
	var b := B.make(BASE, [])
	var h := b.host()
	t.eq([h.steps, h.bracket, h.depth], [5, 2, 2], "宿主读到步数 5、段位 2、深度 2")
	t.eq([b.own().steps, b.own().bracket, b.own().depth], [5, 2, 2], "独立账同值")


## 步数：上下界及相邻、负上限、反向区间
static func run_steps(t: TestCase) -> void:
	for row in [[4, false], [5, true], [8, true], [9, false]]:
		_same(t, "步数 %d 在 [5, 8]" % row[0], _f({"steps": row[0]}), [{"kind": "steps", "min": 5, "max": 8}], row[1])
	_same(t, "负上限 -3 = 不封顶", _f({"steps": 999}), [{"kind": "steps", "min": 0, "max": -3}], true)
	var rev := _same(t, "反向区间 [8, 5]", _f({"steps": 6}), [{"kind": "steps", "min": 8, "max": 5}], false)
	t.eq([rev.own.ranges, rev.host.why], [["empty"], "需要步数 8～5"], "反向区间永不满足，说明照写 8～5")


## 段位：上下界、缺钩子
static func run_bracket(t: TestCase) -> void:
	for row in [[0, false], [1, true], [3, true], [4, false]]:
		_same(t, "段位 %d 在 [1, 3]" % row[0], _f({"bracket": row[0]}), [{"kind": "bracket", "min": 1, "max": 3}], row[1])
	var miss := _f({})
	miss.erase("bracket")
	var r := _same(t, "段位缺失（没接钩子）", miss, [{"kind": "bracket", "min": 0, "max": -1}], false)
	t.eq([r.host.bracket, r.host.why], [-1, "需要段位 ≥ 0"], "缺钩子读 -1，min 0 也不过")


## 侵蚀深度：首层、上下界、没侵蚀
static func run_depth(t: TestCase) -> void:
	_same(t, "首层（刚被侵蚀，深度 0）", _f({"band": 3, "eroded": 3}), [{"kind": "depth", "min": 0, "max": -1}], true)
	_same(t, "还没被侵蚀（深度 -1）", _f({"band": 4, "eroded": 3}), [{"kind": "depth", "min": 0, "max": -1}], false)
	_same(t, "侵蚀没开始", _f({"eroded": -1}), [{"kind": "depth", "min": 0, "max": -1}], false)
	for row in [[3, 0, false], [2, 1, true], [1, 2, true], [0, 3, false]]:
		_same(t, "深度 %d 在 [1, 2]" % row[1], _f({"band": row[0]}), [{"kind": "depth", "min": 1, "max": 2}], row[2])


## 交换两个失败条件：首条原因跟着变，可选性不变
static func run_swap(t: TestCase) -> void:
	var s1 := {"kind": "steps", "min": 10, "max": -1}
	var s2 := {"kind": "depth", "min": 5, "max": -1}
	var a := _same(t, "步数在前", BASE, [s1, s2], false)
	var b := _same(t, "深度在前", BASE, [s2, s1], false)
	t.eq([a.host.why, b.host.why], ["需要步数 ≥ 10", "需要侵蚀深度 ≥ 5"], "首条原因随次序")
	t.eq([a.host.checks, b.host.checks], [[false, false], [false, false]], "两条都不过")
	var all3 := _same(t, "三轴全过", BASE, [{"kind": "steps", "min": 5, "max": 5}, {"kind": "bracket", "min": 2, "max": 2}, {"kind": "depth", "min": 2, "max": 2}], true)
	t.eq(all3.own.ranges, ["[5, 5]", "[2, 2]", "[2, 2]"], "合法范围")


## 改步数或节点后重新取值；锁住时不执行后果、不耗行动点
static func run_refresh_choose(t: TestCase) -> void:
	var spec := [{"kind": "steps", "min": 0, "max": 5}]
	var ok := B.make(BASE, spec)
	var c := ok.choose_copy(0)
	t.eq([c.ret, c.after - c.before, c.pending], [true, 2, false], "可选：副本 choose 成功，耗 2 点，事件了结")
	t.eq([ok.clock.total, ok.ne.pending.is_empty()], [5, false], "原台架不动")
	ok.clock.spend(1)
	var h := ok.host()
	t.eq([h.steps, h.ok], [6, false], "同一台架步数变 6 后重新取值：锁住")
	var locked := B.make(_f({"steps": 6}), spec)
	var lc := locked.choose_copy(0)
	t.eq([lc.ret, lc.after - lc.before, lc.pending], [false, 0, true], "锁住：choose 返回假，不耗行动点，事件仍挂着")
	var free := locked.choose_copy(1)
	t.eq([free.ret, free.after - free.before], [true, 0], "无条件那项照选")
	var dep := [{"kind": "depth", "min": 1, "max": -1}]
	var n0 := B.make(_f({"node": 0}), dep)
	var n1 := B.make(_f({"node": 1, "band": 3}), dep)
	t.eq([n0.host().depth, n1.host().depth, n0.host().ok, n1.host().ok], [2, 0, true, false], "换节点重取深度：2 可选、0 锁住")
	t.eq([n0.own().depth, n1.own().depth], [2, 0], "独立账同值")


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var specs := [{"kind": "steps", "min": 6, "max": -1}, {"kind": "bracket", "min": 1, "max": 3}]
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var b := B.make(BASE, specs, raw)
		outs.append([b.host(), b.choose_copy(0), b.choose_copy(1)])
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s：独立账%s" % [str(raw), "空" if not raw.is_empty() else "有"])
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(BASE, specs)
		reps.append(JSON.stringify([b.host(), b.own(), b.choose_copy(0)]))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
