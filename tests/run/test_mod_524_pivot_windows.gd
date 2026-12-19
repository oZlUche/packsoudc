## MOD-524：环图路线换道窗口和受保护弧段（探针只记账不改决定；种子可复跑）
extends RefCounted

const S := preload("res://core/run/mod_524/mod524_pivot_survey.gd")
const GEN := preload("res://core/run/mod_524/mod524_pivot_gen.gd")


static func _cfg(n: int) -> RingMapConfig:
	return (S.configs()[n] as Array)[1]


static func _has(lines: Array[String], text: String) -> bool:
	for l in lines:
		if l.contains(text):
			return true
	return false


static func run_hooks_change_nothing(t: TestCase) -> void:
	t.begin("MOD-524 · 探针与原生成器同种子出图逐点逐边相同（含 pivot_links / pivot_arcs）")
	for n in 3:
		t.eq(S.differs_from_plain(_cfg(n), 1, 6), [] as Array[int], "%s 种子 1~6" % S.configs()[n][0])


static func run_plans_match_and_hold(t: TestCase) -> void:
	t.begin("MOD-524 · 本卡自算的合流/直连/兜底弧与实际一致，最终图上边在、保护键在、弧上点受保护")
	for n in 3:
		var res := S.run(_cfg(n), 1, 12)
		var c: Dictionary = res.counts
		var name: String = S.configs()[n][0]
		t.eq(int(c.maps), 12, "%s 12 张都生成了" % name)
		t.eq(int(c.mismatch), 0, "%s 期望与实际无出入 %s" % [name, res.notes])
		t.eq(int(c.audit_bad), 0, "%s 最终图逐环对上" % name)
		t.check(int(c.link) > 0 and int(c.arc) > 0, "%s 直连与兜底弧都出现过" % name)


static func run_window_ends_and_wrap(t: TestCase) -> void:
	t.begin("MOD-524 · 窗口两端、跨首尾槽位")
	var res := S.run(_cfg(0), 1, 12)
	var c: Dictionary = res.counts
	t.check(int(c.link_offset_lo) > 0 and int(c.link_offset_hi) > 0, "窗口内外侧两端（偏 -1 / +1）都直连过")
	t.check(int(c.link_wrap) > 0 and int(c.arc_wrap) > 0, "直连与兜底弧都有跨 0 号槽的")
	var gen = GEN.new()
	gen.generate(_cfg(3), 1)
	t.eq(gen.untried_window_rings(), [0, 5] as Array[int], "窗口 ±3（变体）：核心 0 环与最外 5 环落在窗口里却从不试相邻换道")


static func run_missing_slot_shared_dup(t: TestCase) -> void:
	t.begin("MOD-524 · 缺目标槽位、多对共用一个点、重复候选（自由模式真实配置，种子 1）")
	var lines := S.detail(_cfg(1), 1)
	t.check(_has(lines, "兜底 第 2 环 路线 [1, 2] 第 1 次：no_slot"), "路线 1 不走到第 2 环：这一对第 2 次换乘没槽位、悄悄没了")
	t.check(_has(lines, "点被几对共用"), "第 3 环点 37 同时是两对的直连端点")
	var res := S.run(_cfg(1), 1, 12)
	t.check(int(res.counts.dup_cands) > 0, "两次换乘窗口重叠的环上同一对有两个候选，只取第一个")
	t.check(int(res.counts.no_slot) > 0, "缺槽位不是个例")


static func run_existing_vs_fell(t: TestCase) -> void:
	t.begin("MOD-524 · 原来就有的路 vs 计划落空；兜底弧短弧不通走长弧、同槽跳过")
	var gen = GEN.new()
	gen.generate(_cfg(1), 28)
	var existing := false
	for step in gen.adj_log:
		for row in step.rows:
			existing = existing or (row.kind == "link" and row.edge_before)
	t.check(existing, "自由模式种子 28：直连的那条边在换道之前就有，只多了保护键")
	var kinds: Dictionary = {}
	for s in [1, 37]:
		var g = GEN.new()
		g.generate(_cfg(5), s)
		for plan in g.arc_log:
			kinds[plan.kind] = true
		t.eq(g.mismatches, [] as Array[String], "变体 9 环跨空 0 种子 %d 自算一致" % s)
	t.check(kinds.has("long_arc"), "短弧被空白隔断，改走长弧（种子 1）")
	t.check(kinds.has("fell_through"), "两头都断：这一对这一次没有换乘弧（种子 1）")
	t.check(kinds.has("same_cell"), "两条路线在安排环上同一槽：跳过（种子 37）")
