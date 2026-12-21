extends RefCounted

const Board := preload("res://core/inventory/star_board.gd")
const Trial := preload("res://core/inventory/star_trial.gd")
const Scene := preload("res://ui/game/star_trial.tscn")


static func run_grid(t: TestCase) -> void:
	t.begin("星轨实物旋转、跨线读数和失败回滚")
	var board := Board.new("fork")
	t.eq(board.lines().size(), 3, "空线路保留")
	var domino := [Vector2i.ZERO, Vector2i.RIGHT]
	t.check(board.place(1, Vector2i.ONE, domino, "AB"), "放置")
	domino.clear()
	t.eq(board.lines()[0].uids, [1], "长件只读一次")
	t.eq(board.lines()[2].text, "A", "共享交点")
	t.check(board.place(2, Vector2i(1, 2), [Vector2i.ZERO], "C", 0, false), "封存仍占格")
	t.check(not board.rotate(1), "旋转碰撞")
	t.eq(board.uid_at(Vector2i(2, 1)), 1, "原格不变")
	t.eq(board.lines()[1].text, "A", "封存不读")
	board.remove(2)
	t.check(board.rotate(1), "移开后旋转")
	t.eq(board.uid_at(Vector2i(1, 2)), 1, "占格变更")
	t.eq(board.lines()[1].text, "B", "朝向变化")
	t.check(not board.place(1, Vector2i(4, 1), [Vector2i.ZERO], "A"), "越界")
	t.eq(board.symbol(1), "B", "移动失败仍保留")
	t.check(not board.place(3, Vector2i.ZERO, [Vector2i.ZERO, Vector2i.ZERO], "B"), "重复格")
	var cross := Board.new()
	cross.place(1, Vector2i(1, 0), [Vector2i.ZERO], "C")
	t.eq(cross.lines()[0].text, "", "空横线")
	t.eq(cross.lines()[1].text, "C", "竖线序号不变")
	var ruler := Board.new("ruler")
	for i in [0, 3]:
		ruler.place(i + 1, Vector2i(i, 0), [Vector2i.ZERO], "B")
	t.eq(ruler.lines()[0].text, "BB", "空格不断线")


static func _line(text: String) -> Dictionary:
	return {"text":text, "uids":range(text.length())}


static func run_resolution(t: TestCase) -> void:
	t.begin("连续配方最长优先，停用后重新选取，命中外强化")
	var trial := Trial.new()
	var lines := [_line("AABA"), _line("BBAA"), _line("AACA")]
	var hits := trial.resolve(lines)
	t.eq(hits[0].id, "ABA", "长优先")
	t.eq(hits[0].uids, [1, 2, 3], "实物顺序")
	t.eq(hits[0].extra, {"A":1}, "前缀")
	t.eq(hits[1].id, "BB", "同长最早")
	t.eq(hits[2].extra, {"A":1}, "隔无关元素仍强化")
	trial.disabled["ABA"] = true
	t.eq(trial.resolve(lines)[0].id, "AA", "停用回退")
	t.eq(trial.resolve([_line("ACBA")])[0], {}, "不跳元素")
	var r := {"id":"ABCD", "pattern":"ABCD", "boost":"A", "enabled":true, "learned":true, "available":true}
	t.eq(Trial.Matcher.resolve([_line("DCBA")], [r]), [{}], "不反读")
	for flag in ["enabled", "available", "learned"]:
		var off := r.duplicate()
		off[flag] = false
		t.eq(Trial.Matcher.resolve([_line("ABCD")], [off]), [{}], flag)
	t.eq(Trial.Matcher.resolve([{"text":"ABCD", "uids":[]}], [r]), [{}], "错位输入")


static func run_effects(t: TestCase) -> void:
	t.begin("试战锁定、首次有效触发和每战重置")
	var trial := Trial.new()
	var hits := trial.resolve([_line("BBB"), _line("CCC"), _line("DDD")])
	trial.start(hits, 0, 48)
	t.eq(trial.heal(5, 0), 0, "满血不消耗")
	t.eq(trial.heal(5, 30), 10, "细流")
	t.eq(trial.heal(5, 30), 5, "第二次不触发")
	t.eq(trial.weapon_hit(0), 0.0, "无直击")
	t.eq(trial.weapon_hit(100), 130.0, "蓄燃")
	t.eq(trial.weapon_hit(100), 100.0, "再次直击")
	t.eq(trial.paid_weapon(0), 0, "免费不消耗")
	t.eq(trial.paid_weapon(5), 2, "顺风")
	t.eq(trial.paid_weapon(5), 0, "只返一次")
	trial.start(hits, 0, 48)
	t.eq(trial.heal(5, 7), 7, "重置且不溢出")
	trial.start(trial.resolve([_line("AABA")]), 80, 40)
	t.eq(trial.armor, 16.0, "负重封顶")
	trial.start(trial.resolve([_line("ABAB")]), 0, 48)
	t.eq(trial.armor, 0.0, "空载")


static func frame_trial(t: TestCase, root: Window) -> void:
	t.begin("试摆操作到结算")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.simulate()
	t.eq(scene.trial.armor, 28.0, "三线石座")
	scene.select_tool("turn", "旋转")
	scene.grid.get_child(5).pressed.emit()
	scene.simulate()
	t.check(is_equal_approx(scene.trial.armor, 10.8), "中心旋转后只剩负重前行")
	scene.toggle("ABA")
	scene.simulate()
	t.eq(scene.trial.armor, 0.0, "停用")
	scene.reset("ruler")
	t.eq(scene.grid.get_child_count(), 8, "换盘")
	scene.free()
