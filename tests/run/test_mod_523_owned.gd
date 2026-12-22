extends RefCounted
const Capture := preload("res://tools/mod_523_capture.gd")


static func run(t: TestCase) -> void:
	t.begin("MOD-523 玩家归属与退款")
	var db := ItemDatabase.new()
	db.load_dir()
	for in_run in [false, true]:
		for service in [true, false]:
			var active: ItemDatabase = db if service else null
			var first := Capture.capture(t, active, in_run, true, true)
			print("MOD523 run=", in_run, " db=", service, " ", JSON.stringify(first))
			first.erase("rows")
			for detail in [true, false]:
				for reporting in [true, false]:
					var next := Capture.capture(t, active, in_run, detail, reporting)
					t.eq(next.rows.size(), (48 if in_run else 16) if detail else 0, "逐项路径数")
					next.erase("rows")
					t.eq(next, first, "关明细或报告再开不改变结果")
			var reopened := Capture.capture(t, active, in_run, true, true)
			t.eq(reopened.rows, Capture.Model.sample(in_run, service).trace, "重开明细恢复路径")
