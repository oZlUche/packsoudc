## MOD-548：换乘窗口在成图中是否还能走通（只读重放；去保护与破坏都是本卡对照，不改正式生成）
extends RefCounted

const S := preload("res://core/run/mod_548/mod548_pivot_survey.gd")
const GEN := preload("res://core/run/mod_548/mod548_pivot_trace.gd")


static func _cfg(n: int) -> RingMapConfig:
	return (S.configs()[n] as Array)[1]


static func run_formal_hold(t: TestCase) -> void:
	t.begin("MOD-548 · 正式规模：有标注的换乘两个方向在成图里都还在窗口内走得通，之后的工序没改判定，路径步步是合法移动")
	for n in 3:
		var res := S.run(_cfg(n), 1, 6)
		var c: Dictionary = res.counts
		var name: String = S.configs()[n][0]
		t.eq(int(c.maps), 6, "%s 6 张成图" % name)
		t.eq(int(c.changed) + int(c.marked_none) + int(c.unmarked_none), 0, "%s 判定没变、没有不可达" % name)
		t.eq(int(c.nav_bad), 0, "%s 每一步 MapNavigator 都认" % name)
		t.eq(int(c.link_lost) + int(c.arc_broken), 0, "%s 直连边与弧上的边都还在" % name)
		var marked := 0
		for k in S.MARKED:
			marked += int(c["%s/window" % k])
		t.check(marked > 0, "%s 有标注的换乘 %d 行全在窗口内" % [name, marked])


static func run_merge_existing_missing(t: TestCase) -> void:
	t.begin("MOD-548 · 合流同点 0 步；直连边原来就有；缺槽位（无标注）仍在窗口内绕得通")
	var made := S.build_like_generate(_cfg(1), 4)
	var merge := false
	for row in S.rows_of(made.gen, made.graph):
		if row.kind == "merge":
			merge = int(row.steps_after) == 0 and row.after == "window"
	t.check(merge, "自由模式种子 4：合流同点，两边 0 步")
	var large: Dictionary = S.run(_cfg(2), 2, 1).counts
	t.check(int(large.link_existing) > 0, "大型种子 2：直连的边在换道前就有")
	var free: Dictionary = S.run(_cfg(1), 1, 3).counts
	t.check(int(free["no_slot/window"]) > 0, "自由模式：缺槽位的那一对仍在窗口内走得通（无标注，不判不通）")


static func run_unprotected(t: TestCase) -> void:
	t.begin("MOD-548 · 去掉换乘保护的对照：最先改步数的是断边；断边概率 0.9 时有换乘只能绕出窗口")
	var res := S.run(_cfg(1), 1, 6, 32, true)
	t.check(int(res.counts.link_lost) + int(res.counts.arc_broken) > 0, "没有保护：直连或弧上的边会被拆")
	t.check(int(res.step_stages.get("break", 0)) > 0, "步数最先变在断边那一步 %s" % [res.step_stages])
	var hard := S.run(_cfg(4), 3, 1, 6, true)
	t.check(int(hard.counts.worse) > 0 and int(hard.stages.get("break", 0)) > 0, "种子 3：断边后判定从窗口内变成绕出窗口")


static func run_damage_and_one_way(t: TestCase) -> void:
	t.begin("MOD-548 · 构造：绕出窗口 / 只能借传送 / 不可达三种判定，单向边两个方向步数不同")
	var got := {}
	for r in S.damage(_cfg(1), 1):
		got["%s|%s" % [r.case, r.dir]] = r.verdict
	t.eq(got.get("B 摘起终点在窗口里的路|i→j"), "outside", "起终点在窗口里的路都摘掉：只能绕出窗口")
	t.eq(got.get("C 终点只剩传送|i→j"), "portal", "终点只剩一条传送：只能借传送")
	t.eq(got.get("D 终点全断|j→i"), "none", "终点全断：不可达")
	var ow := S.one_way(_cfg(1), 1)
	t.check(not ow.is_empty() and int(ow.fwd_steps) != int(ow.back_steps), "单向反例：%s" % [ow])


static func run_portals_ignored(t: TestCase) -> void:
	t.begin("MOD-548 · 传送 4 条：传送边在图上，但换乘判定不靠它")
	var res := S.run(_cfg(3), 1, 4, 6)
	t.check(int(res.counts.portal_edges) > 0, "有传送边 %d 条" % int(res.counts.portal_edges))
	t.eq(int(res.counts["link/portal"]) + int(res.counts["arc/portal"]) + int(res.counts["exit/portal"]), 0, "没有换乘只能借传送")
