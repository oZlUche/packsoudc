## MOD-542：路线长度预算与实际横走步数（本卡自己推每一步、核随机流用量；变体只在本卡里改配置）
extends RefCounted

const S := preload("res://core/run/mod_542/mod542_walk_survey.gd")


static func _cfg(n: int) -> RingMapConfig:
	return (S.configs()[n] as Array)[1]


static func run_formal_scales(t: TestCase) -> void:
	t.begin("MOD-542 · 正式规模：预算合计与环范围、每一步横走、随机流用量都与本卡推算一致，横走边最终在图上且受保护")
	for n in 3:
		var res := S.run(_cfg(n), 1, 8)
		var c: Dictionary = res.counts
		var name: String = S.configs()[n][0]
		t.eq(int(c.maps), 8, "%s 8 张都成图" % name)
		t.eq(int(c.mismatch), 0, "%s 推算无出入 %s" % [name, res.notes])
		t.eq(int(c.audit_bad), 0, "%s 横走边对上最终图" % name)
		t.eq(int(c.walked_steps) + int(c.unspent_steps), int(c.budget_steps), "%s 实走 + 未花 = 预算" % name)


static func run_no_budget(t: TestCase) -> void:
	t.begin("MOD-542 · 系数 1.0：每条路线预算 0，一步不横走（种子 1~4）")
	var res := S.run(_cfg(3), 1, 4, 4)
	t.eq(int(res.counts.budget_steps), 0, "预算 0")
	t.eq(int(res.counts.walked_steps), 0, "实走 0")
	t.eq(int(res.counts.zero_budget_route), int(res.counts.routes), "每条路线都是 0 预算")


static func run_walk_shapes(t: TestCase) -> void:
	t.begin("MOD-542 · 同环连走、反向走通、两边都堵、先后抢点、最内环不查向内")
	var res := S.run(_cfg(4), 1, 4, 4)
	var c: Dictionary = res.counts
	t.check(int(c.consecutive) > 0, "系数 3.0：同一环连走两步以上")
	t.check(int(c.reversed) > 0, "先试的方向不通、反向走通")
	t.check(int(c.partial) > 0 and int(c.unspent_steps) > 0, "两边都走不动就停，余下的步数作废（不挪到别的环）")
	t.check(int(c.contended) > 0, "被同一环里先走的路线刚走出来的点挡住")
	t.check(int(c.inner_ring) > 0, "第 1 环也横走（不查向内）")
	t.eq(int(c.mismatch), 0, "推算一致 %s" % [res.notes])


static func run_block_reasons(t: TestCase) -> void:
	t.begin("MOD-542 · 堵的原因：跨空 0 → 没有下一个点；间隔 4 → 离别的路线太近；漂移 0 → 挪过去就没法向内；同时出现被迫横挪")
	var a: Dictionary = S.run(_cfg(5), 1, 4, 4).counts
	t.check(int(a.stop_no_next) > 0, "跨空 0：下一个槽是空的就算到头")
	var b: Dictionary = S.run(_cfg(6), 1, 4, 4).counts
	t.check(int(b.stop_too_close) > 0, "间隔 4：离别的路线落点太近")
	var d := S.run(_cfg(7), 1, 4, 4)
	t.check(int(d.counts.stop_dead_end) > 0, "漂移 0：挪过去向内没落点")
	t.check(int(d.counts.detour) > 0, "漂移 0：正对空白区的被迫横挪，与预算分开记")
	t.eq(int(d.counts.mismatch), 0, "推算一致 %s" % [d.notes])


static func run_zone_never(t: TestCase) -> void:
	t.begin("MOD-542 · 高危区那一条在骨架时从不触发（高危区在骨架之后才铺）")
	var hit := 0
	for n in 8:
		hit += int(S.run(_cfg(n), 1, 3, 4).counts.stop_zone)
	t.eq(hit, 0, "8 套配置都没因高危区停下")
