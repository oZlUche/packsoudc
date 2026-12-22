extends RefCounted
const Model := preload("res://core/run/mod_523/owned.gd")


static func capture(t: TestCase, db: ItemDatabase, in_run: bool, detail: bool, reporting: bool) -> Dictionary:
	var m := Model.sample(in_run, db != null, detail)
	var d: Dictionary = m.input.duplicate(true)
	var roots: Array = Model.ROOTS_RUN if in_run else Model.ROOTS_META
	var tag := "%s db=%s trace=%s report=%s " % ["run" if in_run else "meta", db != null, detail, reporting]
	var report := SaveReport.new() if reporting else null
	var host_roots := SaveReconcile.RUN_ROOTS if in_run else SaveReconcile.META_ROOTS
	var direct: Dictionary = d.duplicate(true)
	t.eq(SaveReconcile.items(direct, db, null, host_roots), m.total, tag + "items 应退")
	t.eq(direct, m.expected, tag + "items 不自行入账")
	if db != null:
		for root in roots:
			var one := Model.container(d, root).duplicate(true)
			t.eq(SaveReconcile._walk(one, db, null, root), 336, tag + root)
			t.eq(one, Model.container(m.expected, root), tag + root + " 路径与空壳")
	var amount := SaveReconcile.run(d, db, report) if in_run else SaveReconcile.meta(d, db, report)
	t.eq(amount, m.total, tag + "实退")
	var expected: Dictionary = m.expected
	if in_run:
		expected.wallet.balance += m.total
	else:
		expected.funds += m.total
	t.eq(d, expected, tag + "整档含 spots、状态、敌方与随机流")
	if reporting:
		t.eq(report.refunded, m.refunded, tag + "逐件来源与退值")
		t.eq(report.replaced, m.replaced, tag + "替换")
		t.eq(report.dropped, m.dropped, tag + "丢弃")
		t.eq(report.refund_total(), amount, tag + "总额")
	for round_no in 2:
		var replay: Dictionary = JSON.parse_string(JSON.stringify(d, "", false))
		var unchanged := replay.duplicate(true)
		var second := SaveReport.new()
		var again := SaveReconcile.run(replay, db, second) if in_run else SaveReconcile.meta(replay, db, second)
		t.eq(again, 0, tag + "重入 %d" % round_no)
		t.eq(replay, unchanged, tag + "重入不改档")
		t.check(second.refunded.is_empty() and second.replaced.is_empty() and second.dropped.is_empty(), tag + "不重复报告")
		d = replay
	for stream in [&"loot", &"hunter"]:
		var actual := RunRNG.from_dict(d.rng).next(stream).randi()
		t.eq(actual, RunRNG.from_dict(m.input.rng).next(stream).randi(), tag + "续抽 " + String(stream))
	return {"rows": m.trace, "funds": d.funds, "wallet": d.wallet.balance, "amount": amount, "rng": d.rng}
