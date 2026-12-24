extends RefCounted

const Road := preload("res://core/run/brutus_road.gd")


static func check_run(t: TestCase, r: RunState) -> void:
	var lv := LevelModule.of(r)
	lv.taken["card_brutus_ration"] = 2
	lv.taken["card_brutus_return_guard"] = 2
	var armor := r.compile_player().baseline.total_of(BattleStats.MAX_ARMOR)
	for n in 6:
		for i in 3:
			Road.arrive(r, MoveIntent.step(i, i + 1, 1), true)
		Road.arrive(r, MoveIntent.teleport(3, 4, 1), true)
		t.eq(BrutusBattle.of(r.compile_player()).ration_pct, 0, "传送不凑第四步")
		Road.arrive(r, MoveIntent.step(4, 5, 1), true)
		t.eq(BrutusBattle.of(r.compile_player()).ration_pct, 12, "四步两层")
		Road.arrive(r, MoveIntent.step(5, 4, 1), false)
		var spec := r.compile_player()
		t.eq(BrutusBattle.of(spec).ration_pct, 12, "预览保留")
		t.eq(spec.baseline.total_of(BattleStats.MAX_ARMOR), armor + roundi(spec.max_hp * 0.072), "回程两层")
		Road.consume(r)
		t.eq(r.compile_player().baseline.total_of(BattleStats.MAX_ARMOR), armor, "消耗整备")
