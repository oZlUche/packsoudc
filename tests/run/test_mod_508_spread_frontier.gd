extends RefCounted
## MOD-508：多源扩散的范围、队列与截止距离。手搭有向小图调 MapGraph.spread，对照按层构造的独立账；另核真实调用处的初值。

const K := preload("res://core/run/mod_508/mod508_keys.gd")
const B := preload("res://core/run/mod_508/mod508_bench.gd")
## 1-2-3-4-1 成环，4 → 5 单行，6 → 5 单行
const ROWS := [[1, 2, false], [2, 3, false], [3, 4, false], [4, 1, false], [4, 5, true], [6, 5, true]]


static func _agree(t: TestCase, label: String, b: Mod508Bench, d0: Dictionary, q0: Array, inside: Dictionary = {}, limit: int = -1) -> Dictionary:
	var h := b.host(d0, q0, inside, limit)
	var o := b.own(d0, q0, inside, limit)
	t.eq(h.dist, o.dist, label + "：距离与独立账一致")
	t.check(h.same_obj, label + "：返回的就是传入的字典（原地改）")
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var off := B.make(6, ROWS, {K.KEY: false})
	t.eq(off.own({1: 0}, [1]), {}, "明细关：独立账为空")
	t.eq(off.host({1: 0}, [1]).dist, B.make(6, ROWS).host({1: 0}, [1]).dist, "明细关不改宿主")


## 单源、环、单行、同层多源、重复起点
static func run_sources(t: TestCase) -> void:
	var b := B.make(6, ROWS)
	var r := _agree(t, "从 1 出发", b, {1: 0}, [1])
	t.eq(r.h.dist, {1: 0, 2: 1, 3: 2, 4: 1, 5: 2}, "成环两头各一步，5 顺单行，6 到不了")
	t.eq(r.h.queue, [1, 2, 4, 3, 5], "队列被追加成访问次序（入参被改）")
	t.eq(r.h.arg_dist, r.h.dist, "入参字典被填满")
	_agree(t, "从 5 出发（单行终点）", b, {5: 0}, [5])
	t.eq(b.host({5: 0}, [5]).dist, {5: 0}, "单行反向走不了")
	t.eq(b.host({6: 0}, [6]).dist, {5: 1, 6: 0}, "6 顺单行到 5")
	r = _agree(t, "同层两源 1、3", b, {1: 0, 3: 0}, [1, 3])
	t.eq(r.h.dist, {1: 0, 2: 1, 3: 0, 4: 1, 5: 2}, "两源各管一半")
	r = _agree(t, "重复起点", b, {1: 0}, [1, 1])
	t.eq([r.h.dist, r.h.queue.slice(0, 2)], [b.host({1: 0}, [1]).dist, [1, 1]], "重复起点结果同单源，队列里留两份")


## 截断、空范围、范围外起点、图外起点
static func run_limit_inside(t: TestCase) -> void:
	var b := B.make(6, ROWS)
	var r := _agree(t, "截止 1", b, {1: 0}, [1], {}, 1)
	t.eq(r.h.dist, {1: 0, 2: 1, 4: 1}, "截止 1：到 1 步为止，不再往外")
	r = _agree(t, "截止 0", b, {1: 0}, [1], {}, 0)
	t.eq(r.h.dist, {1: 0}, "截止 0：只有起点")
	var q: Array[int] = [1]
	t.eq(b.graph.spread({1: 0}, q, {}, -5), {1: 0}, "截止为负：同截止 0，只有起点")
	_agree(t, "空范围 = 不限", b, {1: 0}, [1], {})
	r = _agree(t, "范围 {2, 3}，起点 1 在外", b, {1: 0}, [1], {2: true, 3: true})
	t.eq(r.h.dist, {1: 0, 2: 1, 3: 2}, "起点在范围外照样展开，4、5 不进")
	r = _agree(t, "图外起点 99", b, {99: 0}, [99])
	t.eq(r.h.dist, {99: 0}, "图外起点只留它自己")


## 不等距起点换序、预填未入队
static func run_order_prefill(t: TestCase) -> void:
	var b := B.make(6, ROWS)
	var good := _agree(t, "不等距起点，近的先入队 [3, 1]", b, {1: 5, 3: 0}, [3, 1])
	t.eq(good.h.dist, {1: 5, 2: 1, 3: 0, 4: 1, 5: 2}, "近的先：2、4 各一步")
	var h := b.host({1: 5, 3: 0}, [1, 3])
	var o := b.own({1: 5, 3: 0}, [1, 3])
	t.eq(B.gap(h.dist, o.dist), {2: [6, 1], 4: [6, 1], 5: [7, 2]}, "远的先入队 [1, 3]：2、4、5 按远源记成 6、6、7，与按层不同")
	var p := _agree(t, "预填 2 = 7 未入队", b, {1: 0, 2: 7}, [1])
	t.eq([p.h.dist[2], p.o.frozen], [7, {2: 7}], "预填点保持 7、不展开，独立账单列")
	p = _agree(t, "预填 4 = 9 未入队", b, {1: 0, 4: 9}, [1])
	t.check(not p.h.dist.has(5), "预填的 4 挡住了只能经它到的 5")


## 二次续跑：同截止不变；放宽截止接着走 = 新跑一次
static func run_again(t: TestCase) -> void:
	var b := B.make(6, ROWS)
	var first := b.host({1: 0}, [1], {}, 1)
	var same := b.again(first, {}, 1)
	t.eq(same.dist, first.dist, "同截止再跑：结果不变")
	var wide := b.again(first, {}, 3)
	t.eq(wide.dist, b.host({1: 0}, [1], {}, 3).dist, "放宽到 3 接着跑 = 新跑截止 3")
	t.eq(wide.queue, [1, 2, 4, 3, 5], "续跑后队列接着追加")


## 真实调用处：都按「起点 0、队列 = 起点」传，结果与独立账一致
static func run_real(t: TestCase) -> void:
	var r := B.real(3)
	t.check(r.nodes > 20 and r.extracts > 0 and r.entries > 0, "真实环图 %d 点、%d 撤离、%d 出生" % [r.nodes, r.extracts, r.entries])
	for k in ["distance_map", "distances_to_type", "within_steps", "reachable_from"]:
		t.eq(r[k], {}, "真实调用 %s 与独立账一致" % k)
