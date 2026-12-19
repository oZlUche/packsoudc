## MOD-578：环图类型分配的重复遍历与耗时来源（重放、阶段计时、记账；小段种子，整段在工具里）
extends RefCounted

const S := preload("res://core/run/mod_578/mod578_survey.gd")
const COUNTER := preload("res://core/run/mod_578/mod578_work_counter.gd")
const TIMER := preload("res://core/run/mod_578/mod578_stage_timer.gd")

static var _runs: Dictionary = {}


static func _run(name_: String) -> Dictionary:
	if not _runs.has(name_):
		for c in S.configs():
			if c[0] == name_:
				_runs[name_] = S.run(c[1], 5301, 5304, 1)
	return _runs[name_]


static func run_replay_same(t: TestCase) -> void:
	t.begin("重放与生成时一样；只计阶段、计阶段加记账与原版的图和随机流一样")
	for name_ in ["medium", "large"]:
		var r := _run(name_)
		t.check(int(r.tries) > 0, "%s 有填类型的尝试" % name_)
		t.eq(int(r.orig_match), int(r.tries), "%s 每次重放的类型与生成时一样" % name_)
		t.eq(r.diffs, [], "%s 三种重放没有差异" % name_)


static func run_groups(t: TestCase) -> void:
	t.begin("按种子结局分组，组内种子数加起来等于种子数")
	for name_ in ["medium", "large"]:
		var r := _run(name_)
		var n := 0
		var tries := 0
		for g in S.GROUPS:
			n += int(r.groups[g].seeds)
			tries += int(r.groups[g].tries)
		t.eq(n, int(r.seeds), "%s 分组种子数" % name_)
		t.eq(tries, int(r.tries), "%s 分组尝试数" % name_)
	t.check(int(_run("large").groups.coverage.seeds) > 0, "large 前几个种子里有覆盖重试")


static func run_counts_consistent(t: TestCase) -> void:
	t.begin("记账对得上：重复 + 重算 不超过调用数；分阶段加起来等于总数")
	for name_ in ["medium", "large"]:
		var r := _run(name_)
		for h in r.work:
			var w: Dictionary = r.work[h]
			t.check(int(w.same) + int(w.changed_same) + int(w.changed_diff) <= int(w.calls), "%s %s 分类不超过调用数" % [name_, h])
			t.check(int(w.same_usec) <= int(w.usec), "%s %s 重复耗时不超过总耗时" % [name_, h])
			var sum := 0
			for st in r.by_stage:
				sum += int((r.by_stage[st] as Dictionary).get(h, {}).get("calls", 0))
			t.eq(sum, int(w.calls), "%s %s 分阶段调用数之和" % [name_, h])


static func run_nearest_style_twice(t: TestCase) -> void:
	t.begin("按权重抽类型：路线外的点先记最近路线风格、再在权重里问一遍，第二遍都在同一状态上")
	for name_ in ["medium", "large"]:
		var st: Dictionary = (_run(name_).by_stage.get("by_weights", {}) as Dictionary).get("nearest_style", {})
		t.check(int(st.get("calls", 0)) > 0, "%s 有问最近路线风格" % name_)
		t.eq(int(st.calls), 2 * int(st.same), "%s 一半是同一状态上的重复" % name_)


static func run_same_state_detected(t: TestCase) -> void:
	t.begin("记账判重：同一参数、同一状态再问一次算重复；改过类型后算重算")
	var c: Array = S.configs()[0]
	var b := S.build_seed(c[1], 5301)
	var cap: Dictionary = b.attempts[-1].cap
	var w = COUNTER.new()
	S.replay(c[1], cap, w)
	var before: int = w.work.get("far_from_extracts", {}).get("same", 0)
	w.stage = "probe"
	w._far_from_extracts(1, 3)
	w._far_from_extracts(1, 3)
	t.eq(int(w.work.far_from_extracts.same), before + 1, "同一状态第二次算重复")
	var n: MapNode = w._g.get_node(2)
	w._put_type(2, n.type, false)
	var changed: int = int(w.work.far_from_extracts.changed_same) + int(w.work.far_from_extracts.changed_diff)
	w._far_from_extracts(1, 3)
	t.eq(int(w.work.far_from_extracts.changed_same) + int(w.work.far_from_extracts.changed_diff), changed + 1, "改过类型后算重算")


static func run_stage_times(t: TestCase) -> void:
	t.begin("阶段计时互斥：各阶段之和不超过整次 assign")
	var c: Array = S.configs()[1]
	var b := S.build_seed(c[1], 5301)
	var r := S.replay(c[1], b.attempts[-1].cap, TIMER.new())
	var sum := 0
	for st in r.typer.stage_usec:
		t.check(S.TIMER.STAGES.has(st), "阶段 %s 在列表里" % st)
		sum += int(r.typer.stage_usec[st])
	t.check(sum <= int(r.usec), "阶段之和 %d ≤ 整次 %d" % [sum, int(r.usec)])
	t.eq((r.typer.stage_usec as Dictionary).size(), S.TIMER.STAGES.size(), "每个阶段都走到")
