extends RefCounted

const Scene := preload("res://ui/game/star_trial.tscn")
const Move := preload("res://core/inventory/star_move.gd")
const Forecast := preload("res://core/inventory/star_forecast.gd")
const Distance := preload("res://core/inventory/star_distance.gd")
const Trial := preload("res://core/inventory/star_trial.gd")


static func run_forecast(t: TestCase) -> void:
	t.begin("换名预测保留真实冷却与强化")
	var trial := Trial.new()
	var clock := Distance.new()
	clock.evaluate([{"id":"BB"}], true)
	var lines := [{"text":"AA","uids":[1,2]}]
	var future := Forecast.forecast(lines, trial, clock, 0)
	t.eq(future.remaining, [2], "下一战换名锁两步")
	t.eq(clock.remaining(0), 0, "未扣真实距离")
	t.eq(clock._last_ids[0], "BB", "未改旧名")
	clock.evaluate(trial.resolve(lines), true)
	var overlap := [{"text":"AABA","uids":[1,2,3,4]}]
	var kept := Forecast.forecast(overlap, trial, clock, 0)
	t.eq(kept.hits[0].id, "AA", "冷却期仍用旧名")
	t.eq(kept.hits[0].extra.A, 1, "按新盘强化")
	trial.disabled["AA"] = true
	t.check(Forecast.forecast(overlap, trial, clock, 0).hits[0].is_empty(), "禁用后休眠")
	clock.travel(2)
	t.eq(Forecast.forecast(overlap, trial, clock, 0).hits[0].id, "ABA", "到期可换")


static func frame_move(t: TestCase, root: Window) -> void:
	t.begin("试摆桌悬停、取消和移动实物")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.select_tool("move", "移动整件")
	var original: Array = scene.board.lines()
	scene.grid.get_child(5).pressed.emit()
	scene.grid.get_child(15).mouse_entered.emit()
	t.check(scene.status.text.contains("落点预览"), "悬停预览")
	t.eq(scene.board.lines(), original, "预览无写入")
	scene.cancel_move()
	t.eq(scene.board.lines(), original, "取消保留三线")
	scene.reset("fork")
	scene.selected = "knife"
	scene.edit(Vector2i.ZERO)
	scene.selected = "whetstone"
	scene.edit(Vector2i(1, 0))
	scene.select_tool("move", "移动整件")
	scene.edit(Vector2i.DOWN)
	scene.edit(Vector2i.ONE)
	t.eq(scene.board.uid_at(Vector2i.ONE), 2, "不覆盖另一件")
	t.check(Move.project(scene.board, Vector2i.DOWN, Vector2i.ZERO) == null, "负坐标不裁切")
	scene.edit(Vector2i(0, 2))
	t.eq(scene.board.uid_at(Vector2i.ZERO), 0, "旧格释放")
	t.eq(scene.board.uid_at(Vector2i.DOWN), 1, "允许与自身重叠")
	t.eq(scene.board.uid_at(Vector2i(0, 2)), 1, "保持点选位置")
	t.check(scene.battle_layout() != null, "移位后实物仍可参战")
	scene.free()


static func frame_commit(t: TestCase, root: Window) -> void:
	t.begin("移走中间元素后，预演与实际换名一致")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.reset("cross")
	for x in 3:
		scene.selected = "B" if x == 1 else "A"
		scene.edit(Vector2i(x, 1))
	scene.simulate()
	scene.select_tool("move", "移动整件")
	scene.edit(Vector2i.ONE)
	scene.preview_move(Vector2i.ZERO)
	t.check(scene.status.text.contains("石座") and scene.status.text.contains("余 2 步"), "落点预示换名")
	t.eq(scene.distance.remaining(0), 0, "悬停不锁线")
	scene.edit(Vector2i.ZERO)
	t.eq(scene.distance.remaining(0), 0, "落子不锁线")
	scene.simulate()
	t.eq(scene.distance.locked_id(0), "AA", "试战切为石座")
	t.eq(scene.distance.remaining(0), 2, "实际冷却与预演一致")
	scene.free()
