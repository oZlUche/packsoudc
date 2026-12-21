extends RefCounted

const Capture := preload("res://tools/mod_674_capture.gd")


static func run_aim(t: TestCase) -> void:
	t.begin("MOD-674 实格预测与正式预览、投放")
	var db := Capture.Rig.F279._db()
	for kind in ["single", "mix", "double", "multi", "edge", "no_query", "no_drop", "neither"]:
		for grab in (3 if kind in ["mix", "double", "single"] else 1):
			var row := Capture.capture(db, kind, grab)
			print("MOD674 ", JSON.stringify(row))
			t.check(row.ok, JSON.stringify(row))


	# 构造带孔足迹，包围盒内的搭档不应被算成第二件。
	var shape := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]
	var grid := {Vector2i.ZERO:1, Vector2i.RIGHT:1, Vector2i.ONE:2}
	var pair := {1:true, 2:true}
	t.eq(Capture.Aim.decide(shape, grid, Vector2i.ZERO, pair).target, 1, "实格去重")
	t.eq(Capture.Aim.decide(shape, grid, Vector2i.ZERO, pair, true, true, true).target, 0, "整组不合成")
