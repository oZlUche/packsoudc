extends RefCounted
## MOD-497：同一对节点间多条路的实际走法与费用。手搭小图，宿主沿 edge_between / available_moves / edge_for_step / resolve_step / step_to，
## 每次走用新副本；对照只读路表的独立账。

const K := preload("res://core/run/mod_497/mod497_keys.gd")
const B := preload("res://core/run/mod_497/mod497_bench.gd")


## 只读视图与实走都对独立账；返回宿主两份
static func _agree(t: TestCase, label: String, b: Mod497Bench, at: int, to: int, seen: Array = []) -> Dictionary:
	var v := b.host_view(at, to)
	var w := b.walk(at, to, seen)
	var o := b.own(at, to, seen)
	t.eq([v.moves, v.between, v.step_edge, v.kind, v.cost], [o.moves, o.between, o.step_edge, o.kind, o.cost], label + "：目标表、边身份、意图与费用一致")
	t.eq(w.ok, o.ok, label + "：能不能走一致")
	if w.ok:
		t.eq([w.at, w.clock, w.explore, String(w.kind)], [to, o.cost, o.explore, o.kind if o.cost > 0 else ""], label + "：位置、行动点、探索、记账种类（零费不记账）")
	else:
		t.eq([w.at, w.clock, w.explore], [at, 0, 0], label + "：拒绝时位置、时钟、探索不动")
	return {"v": v, "w": w, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var on := B.make(2, [[1, 2, false, "", 2]])
	var off := B.make(2, [[1, 2, false, "", 2]], {K.KEY: false})
	t.eq(off.own(1, 2), {}, "明细关：独立账为空")
	t.eq([off.host_view(1, 2), off.walk(1, 2)], [on.host_view(1, 2), on.walk(1, 2)], "明细关不改宿主")


## 反向单行在前：edge_between 给的是那条走不了的，实际走后加入的双向路
static func run_reverse_first(t: TestCase) -> void:
	var b := B.make(2, [[2, 1, true, "", 3], [1, 2, false, "", 1]])
	var r := _agree(t, "反向单行在前，1 → 2", b, 1, 2)
	t.eq([r.v.between, r.v.step_edge, r.w.clock], [0, 1, 1], "仅相连的是第 0 条（花 3），实走第 1 条（花 1）")
	r = _agree(t, "反过来 2 → 1", b, 2, 1)
	t.eq([r.v.step_edge, r.w.clock], [0, 3], "从单行起点那头走第 0 条，花 3")
	var only := B.make(2, [[2, 1, true, "", 1]])
	r = _agree(t, "只有反向单行，1 → 2", only, 1, 2)
	t.eq([r.v.between, r.v.step_edge, r.v.moves, r.w.refused], [0, -1, [], "not_adjacent"], "相连但走不了：不在目标表，拒绝为不相邻")


## 双向路与传送边互换次序：先加入的那条定意图
static func run_portal_order(t: TestCase) -> void:
	var a := B.make(2, [[1, 2, false, "", 2], [1, 2, false, "portal", 5]])
	var r := _agree(t, "双向路在前", a, 1, 2)
	t.eq([r.v.kind, r.w.clock, r.w.explore, r.v.moves], ["step", 2, 1, [2]], "走路、花 2、探索 +1，目标表去重")
	var b := B.make(2, [[1, 2, false, "portal", 5], [1, 2, false, "", 2]])
	r = _agree(t, "传送边在前", b, 1, 2)
	t.eq([r.v.kind, r.w.clock, r.w.explore, r.w.distance, r.w.first], ["teleport", 5, 0, 1, true], "传送、花 5、不算探索步、路程一条、首次到达")
	var c := B.make(2, [[2, 1, true, "portal", 0], [1, 2, false, "", 4]])
	r = _agree(t, "反向单行传送在前", c, 1, 2)
	t.eq([r.v.kind, r.w.clock], ["step", 4], "单行传送从这头走不了，改走后面的路")


## 同端不同费用：按次序不按便宜
static func run_costs(t: TestCase) -> void:
	var b := B.make(3, [[1, 2, false, "", 4], [2, 1, false, "", 1], [1, 2, false, "", 2], [1, 3, false, "", 1]])
	var r := _agree(t, "三条同端不同费用", b, 1, 2)
	t.eq([r.v.step_edge, r.w.clock, r.v.moves], [0, 4, [2, 3]], "走第一条花 4（不取最便宜的 1），目标表 [2, 3]")
	r = _agree(t, "到过的点", b, 1, 2, [2])
	t.eq([r.w.explore, r.w.first], [0, false], "到过：不加探索、不是首次")
	var z := B.make(3, [[1, 3, false, "portal", 0]])
	r = _agree(t, "零费传送", z, 1, 3)
	t.eq([r.w.clock, r.w.explore, r.w.first, r.w.distance], [0, 0, true, 1], "零费传送：不花行动点、不加探索、首次到达")
	t.eq(String(r.w.kind), "", "零费传送不进时钟的记账原因")
	var neg := B.make(2, [[1, 2, false, "", -1], [1, 2, false, "", 1]])
	r = _agree(t, "负费路在前", neg, 1, 2)
	t.eq([r.v.cost, r.w.ok, r.w.refused, r.w.at], [-1, false, "stale", 1], "解析出负费意图被拒（不退到后面那条），原地不动")


## 无路、同点、存读后再走
static func run_none_reload(t: TestCase) -> void:
	var b := B.make(3, [[1, 2, false, "", 2], [2, 1, true, "portal", 7]])
	var r := _agree(t, "没有路，1 → 3", b, 1, 3)
	t.eq([r.v.between, r.w.refused], [-1, "not_adjacent"], "无路：不相连、拒绝")
	r = _agree(t, "同一点", b, 1, 1)
	t.eq(r.w.ok, false, "原地不算一步")
	var fresh := b.walk(2, 1)
	var back := b.walk_reloaded(2, 1)
	t.eq([back.ok, back.at, back.spent, back.explore, back.same_edges], [fresh.ok, fresh.at, fresh.clock, fresh.explore, true], "存读后再走 2 → 1：与新副本一致（走第 0 条花 2）")
	t.eq(b.graph.edges.size(), 2, "走动都在副本上，原图不动")
