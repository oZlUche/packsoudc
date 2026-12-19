## MOD-500：删点重连后的邻接索引、区域、出入口与路线引用（独立小图，不碰正式地图）
extends RefCounted

const M := preload("res://core/run/mod_500/mod500_graph_edit.gd")


static func _by(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[r.label] = r
	return out


static func run_index_each_step(t: TestCase) -> void:
	t.begin("MOD-500 · 每步关联边、可走邻居、出入口、区域与独立表一致，没碰到的点不变")
	var rows := M.steps()
	t.eq(rows.size(), 11, "11 步")
	for r in rows:
		t.check(r.match, "%s：%s" % [r.label, "一致" if r.match else str(r.bad)])
	var s := _by(rows)
	t.check(not s["拒绝自环 2—2"].ok and s["拒绝自环 2—2"].v1 == s["拒绝自环 2—2"].v0, "自环：拒绝，version 不变")
	t.check(not s["拒绝缺端点 2—99"].ok and s["拒绝缺端点 2—99"].v1 == s["拒绝缺端点 2—99"].v0, "缺端点：拒绝，version 不变")
	t.eq(s["删平行边里双向那条 2—5"].edges, 6, "平行边删一条，单向那条还在")


static func run_removals(t: TestCase) -> void:
	t.begin("MOD-500 · 门点兼入口、删空最后一区、重复删除")
	var s := _by(M.steps())
	var gate: Dictionary = s["删出生点兼门点 3"]
	t.eq(gate.entries, [1], "入口 3 清掉")
	t.eq(gate.zones[1], {"members": [4], "gates": []}, "区 1 剩成员 4、没有门点，区还在")
	t.check(not s["删区 2 唯一成员兼终点 6"].zones.has(2) and s["删区 2 唯一成员兼终点 6"].goals.is_empty(), "区 2 成员删空：区删掉，终点清掉")
	var again: Dictionary = s["重复删除 6"]
	t.check(not again.ok and again.v1 == again.v0, "重复删点：false，version 不变")
	t.eq(s["删区 1 剩下的 4（删空最后一区）"].zones, {}, "最后一区删空：区域表空")
	var edge_again: Dictionary = s["再删同一条边"]
	t.check(edge_again.v1 == edge_again.v0 + 1 and edge_again.edges == 6, "再删不在的边：什么都没删，version 仍 +1")
	var dup := M.dup_member()
	t.check(dup.zone_kept and dup.members == [2] and dup.gates == [2], "区成员重复写同一点：只删掉一次，留下指向已删点的成员")


static func run_routes_and_reload(t: TestCase) -> void:
	t.begin("MOD-500 · 路线原样保留：残留引用与复用编号后重新指向；存读重建")
	var s := _by(M.steps())
	t.eq(s["删区 1 剩下的 4（删空最后一区）"].missing, ["0:6", "0:3", "0:4", "1:3", "1:6", "1:4"], "路线里指向已删点的引用都留着")
	var reuse: Dictionary = s["复用编号加点并接回 2"]
	t.check(reuse.ok, "next_free_id 给出最小空号 3")
	t.eq(reuse.repointed, ["0:3", "1:3"], "复用编号 3：两条路线（含第二条的出生点）改指新点")
	var back: Dictionary = s["存读重建"]
	t.check(back.match and back.same_bytes, "存读之后索引与区域一致，导出逐字节相同")
	t.eq(back.repointed, ["0:3", "1:3"], "读回来照样指向新点")
	t.check(back.v1 != back.v0, "version 不进存档：读回来重新数 %d（存前 %d）" % [back.v1, back.v0])
