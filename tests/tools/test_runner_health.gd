## 这里只拦截明确的恒真写法，策划数值、存档快照等预期值保留独立来源。
extends RefCounted

const Runner := preload("res://tests/run_tests.gd")


static func run_accounting(t: TestCase) -> void:
	t.begin("测试统计 · 跳过与缺口分开，二者都不增加通过数")
	var probe := TestCase.new()
	probe.begin("probe")
	probe.skip("仅选装资源")
	t.eq(probe.skips, ["[probe] 仅选装资源"], "保留原因")
	t.check(probe.passed(), "允许的跳过不算失败")
	probe.uncovered("必测样本缺失")
	t.check(not probe.passed(), "缺口阻断")
	probe.skip("  ")
	t.eq(probe.gaps.size(), 2, "无原因跳过阻断")
	t.eq(probe.checks, 0, "均不算断言")
	t.check(probe.failures.is_empty(), "不混入断言失败")


static func run_constants(t: TestCase) -> void:
	t.begin("静态审计 · 禁止固定通过和变量自比")
	var rule := RegEx.new()
	var pattern := r"^\s*t\.(?:check\(\s*(?:true\s*,|[^,]+\bor\s+true\s*,|(\w+)\s*==\s*\1\s*,)|(?:eq|ne)\(\s*(\w+)\s*,\s*\2\s*,)"
	t.eq(rule.compile(pattern), OK, "审计表达式可用")
	for example in ["t.check(true, msg)", "t.check(open or true, msg)", "t.eq(val, val, msg)", "t.check(v == v, msg)"]:
		t.not_null(rule.search(example), example)
	t.is_null(rule.search("t.eq(actual, expected, msg)"), "独立预期值允许")
	var issues: Array[String] = []
	for path in Runner.discover():
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			if rule.search(lines[i]) != null:
				issues.append("%s:%d" % [path, i + 1])
	t.eq(issues, [], "疑似无效断言")
