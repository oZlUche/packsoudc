extends RefCounted
## MOD-547：改型后实际保底份额。构造的改型序列验掉到保底以下、恢复、原因、空分母、临界取整、无保底类型、撤离替换与宿主答复对照；
## 实图用真实生成器出图，记录版重跑须与真实出图相同。

const K := preload("res://core/run/mod_547/mod547_keys.gd")
const S := preload("res://core/run/mod_547/mod547_share.gd")


## 路线 0 = 搜索风格（search 至少八成），路线 1 = 战斗风格（无保底）；点 1..n 都在环 1，核心 0
static func _m(route0: Array, route1: Array, start: Dictionary, events: Array) -> Dictionary:
	var g := MapGraph.new()
	var ids := {0: true}
	for id in route0 + route1:
		ids[int(id)] = true
	for id in start:
		ids[int(id)] = true
	for id in ids:
		var n := MapNode.new()
		n.id = int(id)
		n.layout = {"ring": 0 if int(id) == 0 else 1}
		n.type = StringName(start.get(id, "battle"))
		g.add_node(n)
	g.goal_ids = [0] as Array[int]
	g.routes = [{"node_ids": route0, "style": "search"}, {"node_ids": route1, "style": "combat"}] as Array[Dictionary]
	var st := {}
	for id in g.node_ids():
		st[id] = String(g.get_node(id).type)
	return {"graph": g, "conf": RingMapConfig.sample(5), "start": st, "events": events}


static func _ev(stage: String, id: int, old: String, new: String, fix := false, asked := false, host_ok: Variant = null) -> Dictionary:
	return {"stage": stage, "id": id, "old": old, "new": new, "fix": fix, "asked": asked, "host_ok": host_ok}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var m := S.real(4, 5)
	t.eq(S.trace(m, {K.KEY: false}), {"own": "off", "why": "set"}, "关：不出明细")
	var m2 := S.real(4, 5)
	t.eq(S._types(m2.graph), S._types(m.graph), "关闭明细不改变出图类型")


static func run_rounding(t: TestCase) -> void:
	var min_ := {"search": 0.8}
	var occ := {1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1}
	var types := {1: "search", 2: "search", 3: "search", 4: "search", 5: "event", 6: "rest"}
	var st := S.state_of([1, 2, 3, 4, 5], occ, types, {}, ["rest", "shop"], min_)
	t.eq([st.pool, st.share.search.need, st.share.search.floor, st.share.search.exact, st.share.search.below], [5, 4.0, 4, true, false], "临界：分母 5 恰要 4 个，4 个达标")
	t.check(not S.allows_leaving(st, min_, "search"), "恰在临界时宿主不许再换走一个搜索点")
	types[6] = "event"
	st = S.state_of([1, 2, 3, 4, 5, 6], occ, types, {}, ["rest", "shop"], min_)
	t.eq([st.pool, st.share.search.need, st.share.search.floor, st.share.search.below], [6, 4.8, 5, true], "分母 6：要 4.8 取整 5，4 个即低于保底")
	st = S.state_of([1, 2, 6], occ, types, {1: true, 2: true, 6: true}, ["rest", "shop"], min_)
	t.eq([st.pool, st.share.search.need, st.share.search.below], [0, 0.0, false], "空分母：保底数 0，不算低于")
	t.eq(st.excl.fixed, 3, "钉死点单列")
	st = S.state_of([1, 2, 2, 3], {1: 1, 2: 2, 3: 2}, types, {}, ["rest", "shop"], min_)
	t.eq([st.excl.dup, st.excl.shared, st.pool], [1, 1, 1], "同一路线重复编号与两路共用点分开列")
	t.check(S.allows_leaving(st, {}, "search"), "无保底类型：换走不受限")


static func run_trace(t: TestCase) -> void:
	# 初配后：1..4 search，5 event（分母 5，恰 4）；之后 4 被撤离点钉死（不查）→ 掉到保底以下；7 改成 search → 恢复
	var start := {1: "battle", 2: "battle", 3: "battle", 4: "battle", 5: "battle", 7: "battle", 8: "rest", 9: "battle"}
	var ev: Array = [_ev("mix", 1, "battle", "search"), _ev("mix", 2, "battle", "search"), _ev("mix", 3, "battle", "search"),
		_ev("mix", 4, "battle", "search"), _ev("mix", 5, "battle", "event"), _ev("mix", 7, "battle", "event"),
		_ev("extracts", 4, "search", "extract", true),
		_ev("calibrate", 7, "event", "search", false, true, true),
		_ev("coverage", 8, "rest", "event"),
		_ev("calibrate", 3, "search", "event", false, true, true)]
	var r := S.trace(_m([1, 2, 3, 4, 5, 7, 8], [9, 0], start, ev))
	t.eq(r.base_at, 6, "起点 = 初配结束")
	var row: Dictionary = r.routes[0]
	t.eq([row.base.pool, row.base.share.search.have, row.base_below], [6, 4, ["search"]], "初配后 6 个分母 4 个搜索点：已低于（4.8）")
	t.eq(row.mix_pool, 7, "初配那一步的分母另列（含后来的喘气处 8）")
	t.eq(row.drops.size(), 1, "掉到保底以下一次（撤离替换之后才恢复又再掉）")
	t.eq(row.recovers.size(), 1, "恢复一次")
	t.eq(row.recovers[0].stage, "calibrate", "7 改成搜索点后恢复")
	t.eq(row.drops[0].stage, "coverage", "喘气处 8 改成普通点：分母变大又掉到保底以下")
	t.eq(row.drops[0].cause, ["pool_grew", "unchecked"], "原因 = 分母变大，且这一步不查保底")
	t.eq(r.mismatch, [{"event": 9, "stage": "calibrate", "id": 3, "old": "search", "own": false, "host": true}], "宿主答复与独立判定不一致时单列")
	t.eq(row.final_below, ["search"], "终图未达")
	t.eq(r.sum.no_floor, 1, "战斗路线无保底类型，不追")
	t.eq(r.leave, {"extracts": [0, 1], "calibrate": [1, 0]}, "换走搜索点：撤离替换不查，校准问过")


static func run_extract_fix(t: TestCase) -> void:
	# 5 个分母 5 个搜索点：撤离点钉死一个 → 分母 4 有 4，仍达标；再一个 → 3/3 仍达标；数量与分母同减不掉到保底以下
	var start := {1: "search", 2: "search", 3: "search", 4: "search", 5: "search"}
	var ev: Array = [_ev("mix", 1, "search", "search"), _ev("extracts", 5, "search", "extract", true), _ev("extracts", 4, "search", "extract", true)]
	var r := S.trace(_m([1, 2, 3, 4, 5], [0], start, ev))
	var row: Dictionary = r.routes[0]
	t.eq([row.final.pool, row.final.share.search.have, row.final.excl.fixed, row.drops.size()], [3, 3, 2, 0], "撤离替换：钉死的撤离点按钉死点单列，分子分母一起减，不掉到保底以下")


static func run_real(t: TestCase) -> void:
	var m := S.real(4, 5)
	t.check(m.built and m.same, "5 环种子 4：记录版重跑 = 真实出图")
	t.check(m.pass, "这张图通过校验")
	var r := S.trace(m)
	t.eq([r.sum.tracked, r.sum.no_floor, r.sum.mismatch, r.sum.final_below], [1, 2, 0, 0], "一条搜索路线有保底，另两条没有；宿主答复全对上；终图达标")
	t.eq(JSON.stringify(S.trace(S.real(4, 5))), JSON.stringify(r), "两轮隔离重放一致")
	var m3 := S.real(3, 5)
	t.check(m3.built and not m3.pass, "5 环种子 3 被拒")
	t.eq(S.trace(m3).sum.final_below, 0, "被拒样本里保底照样达标（拒因不是保底）")
