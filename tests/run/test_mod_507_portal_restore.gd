extends RefCounted
## MOD-507：临时摘除传送边后的图恢复。同一张图上调 MapGenerator.run_without_portals，回调只读；对照旁路独立图与独立账。

const K := preload("res://core/run/mod_507/mod507_keys.gd")
const B := preload("res://core/run/mod_507/mod507_bench.gd")


## 回调里看见的与旁路、独立账一致；恢复后边对象全在、次序 = 独立账预期
static func _check(t: TestCase, label: String, b: Mod507Bench) -> Dictionary:
	var o := b.own()
	var r := b.validate()
	var s := b.side()
	t.check(r.called, label + "：回调调到了")
	t.eq([r.inside.nb, r.inside.reach], [s.nb, s.reach], label + "：回调里的邻接与可达 = 旁路独立图")
	t.eq([r.inside.nb, r.inside.reach, r.inside.order], [o.nb, o.reach, o.roads], label + "：回调里只剩普通路（原序）")
	t.eq(r.after.order, o.restored, label + "：恢复后 = 普通路原序 + 传送边原序")
	t.eq(r.after.count, r.before.count, label + "：边数复原")
	t.eq(r.after.version - r.before.version, 2 * o.portals, label + "：版本号每摘一条、每加一条各 +1")
	return r


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var off := B.make(2, [[1, 2, false, "", 1]], {K.KEY: false})
	t.eq(off.own(), {}, "明细关：独立账为空")
	t.check(off.validate().called, "明细关不改宿主")


static func run_none_only(t: TestCase) -> void:
	var b := B.make(3, [[1, 2, false, "", 1], [2, 3, false, "", 1]])
	var r := _check(t, "无传送", b)
	t.eq([r.after.json, r.after.version], [r.before.json, r.before.version], "无传送：序列化与版本都不变")
	var p := B.make(3, [[1, 3, false, "portal", 0], [2, 3, false, "portal", 2]])
	r = _check(t, "仅传送", p)
	t.eq([r.inside.count, r.inside.reach], [0, [1]], "回调里没有边，起点只到自己")
	t.eq(r.after.json, r.before.json, "仅传送：恢复后序列化一致（原序就是传送原序）")


## 边表交错：普通路与传送交替加入，恢复后传送全排到最后
static func run_interleave(t: TestCase) -> void:
	var b := B.make(4, [[1, 2, false, "portal", 3], [1, 2, false, "", 1], [2, 3, false, "", 1], [3, 4, false, "portal", 0], [1, 4, false, "", 2]])
	var mv := b.moves()
	var r := _check(t, "交错", b)
	t.eq(r.before.order, [0, 1, 2, 3, 4], "之前按加入次序")
	t.eq(r.after.order, [1, 2, 4, 0, 3], "之后普通路在前、传送在后")
	t.check(r.after.json != r.before.json, "序列化变了（边次序）")
	t.eq(r.after.nb, r.before.nb, "邻接不变（内容等价）")
	var mv2 := b.moves()
	t.eq([mv["1-2"], mv2["1-2"]], [["teleport", 3], ["step", 1]], "同端点异类：1 → 2 从传送花 3 变成走路花 1")
	t.eq(B.first_change(mv, mv2), "1-2 [\"teleport\", 3]→[\"step\", 1]", "首处走法变化：1-2")
	t.eq([mv["3-4"], mv2["3-4"]], [["teleport", 0], ["teleport", 0]], "只有传送的点对不受影响")


## 双向与单向、同端异类
static func run_directed(t: TestCase) -> void:
	var b := B.make(3, [[2, 1, true, "portal", 4], [1, 2, true, "", 2], [2, 1, false, "", 5], [2, 3, true, "", 1]])
	var mv := b.moves()
	var r := _check(t, "单向混排", b)
	t.eq(r.inside.nb, {1: [2], 2: [1, 3], 3: []}, "回调里单向只算顺着走的那头")
	var mv2 := b.moves()
	t.eq([mv["2-1"], mv2["2-1"]], [["teleport", 4], ["step", 5]], "2 → 1：单向传送在前变成双向路花 5")
	t.eq([mv["1-2"], mv2["1-2"]], [["step", 2], ["step", 2]], "1 → 2 不受影响")


## 索引预热与连续两次：第一次之后次序稳定
static func run_twice(t: TestCase) -> void:
	var b := B.make(3, [[1, 3, false, "portal", 1], [1, 2, false, "", 1], [2, 3, false, "", 1]])
	b.graph.neighbors(1)     # 预热邻接索引
	var r1 := _check(t, "预热后第一次", b)
	t.eq(r1.after.order, [1, 2, 0], "传送挪到最后")
	var r2 := b.validate()
	t.eq([r2.after.order, r2.after.json], [r1.after.order, r1.after.json], "第二次：次序与序列化都不再变")
	t.eq(r2.inside.reach, r1.inside.reach, "两次回调看见的可达一样")
	t.eq(r2.after.version - r1.after.version, 2, "第二次版本照样 +2")
	var cold := B.make(3, [[1, 3, false, "portal", 1], [1, 2, false, "", 1], [2, 3, false, "", 1]])
	t.eq(cold.validate().after.nb, r1.after.nb, "不预热的冷图结果一样")
	t.eq(r1.after.nb[1], [2, 3], "恢复后索引重建：1 的邻接含传送那头")
