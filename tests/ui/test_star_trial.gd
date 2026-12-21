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
	t.eq(scene.opening_armor, 28.0, "三线石座")
	scene.select_tool("turn", "旋转")
	scene.grid.get_child(5).pressed.emit()
	scene.simulate()
	t.check(is_equal_approx(scene.opening_armor, 10.8), "中心旋转后只剩负重前行")
	scene.toggle("ABA")
	scene.simulate()
	t.eq(scene.opening_armor, 0.0, "停用")
	scene.reset("ruler")
	t.eq(scene.grid.get_child_count(), 8, "换盘")
	scene.free()


static func run_distance(t: TestCase) -> void:
	t.begin("换名按新档位，预览不提交，跨盘与实走保留各线状态")
	var clock := preload("res://core/inventory/star_distance.gd").new()
	var original := [{"id":"AA"}, {"id":"CC"}, {"id":"AA"}]
	var changed := [{"id":"ABA"}, {"id":"DD"}, {"id":"ABCD"}]
	clock.evaluate(changed, false)
	t.eq(clock.evaluate(original, true), original, "首次免费")
	t.eq(clock.remaining(0), 0, "未被预览锁定")
	clock.evaluate(changed, false)
	t.eq(clock.remaining(1), 0, "拟换名无成本")
	clock.evaluate(changed, true)
	t.eq([clock.remaining(0), clock.remaining(1), clock.remaining(2)], [4, 2, 6], "逐线独立")
	clock.evaluate([{}], true)
	clock.travel(0)
	clock.travel(-2)
	t.eq(clock.remaining(0), 4, "失效和等待不减")
	var boosted := [{"id":"ABA", "extra":{"B":1}}]
	var result := clock.evaluate(boosted, true)
	result[0].extra.B = 5
	t.eq(boosted[0].extra.B, 1, "快照隔离")
	t.eq(clock.remaining(0), 4, "恢复并强化不重置")
	clock.travel(2)
	t.eq(clock.remaining(2), 4, "隐藏线路也递减")
	t.eq(clock.evaluate(original, true), [{}, {"id":"CC"}, {}], "只有到期线路能换名")
	clock.travel(20)
	clock.evaluate([{"id":"ABCDA"}, {"id":"ABCDBA"}, {"id":"BB"}], true, 3)
	t.eq([clock.remaining(0), clock.remaining(1), clock.remaining(2)], [6, 9, 2], "校准向上取整")
	t.eq(clock.remaining(-1), 0, "无效线")


static func frame_real_items(t: TestCase, root: Window) -> void:
	t.begin("实物读取、冷却保留原配方、休眠与到期重算")
	var scene = Scene.instantiate()
	root.add_child(scene)
	var items := preload("res://core/inventory/star_items.gd")
	for id in items.ELEMENTS:
		var probe := Board.new("fork")
		var def: ItemDef = scene.db.get_def(id)
		t.check(items.place(probe, 1, Vector2i.ZERO, def), String(id))
		t.eq(probe.symbol(1), items.ELEMENTS[id], "实物元素")
		for cell in def.cells_rotated(0):
			t.eq(probe.uid_at(cell), 1, "真实形状")
	var board := Board.new("ruler")
	t.check(not items.place(board, 1, Vector2i.ZERO, scene.db.get_def(&"shortsword")), "三格剑竖放越界")
	t.check(items.place(board, 1, Vector2i.ZERO, scene.db.get_def(&"shortsword"), 1, true), "横放封存")
	t.eq(board.uid_at(Vector2i(2, 0)), 1, "只旋转一次")
	t.eq(board.lines()[0].text, "", "封存不供能")
	scene.reset("ruler")
	for i in 2:
		scene.select_tool("bandage", "纱布")
		scene.grid.get_child(i).pressed.emit()
	scene.simulate()
	t.eq(scene.result.text.contains("实回 8"), true, "实物细流")
	scene.reset("ruler")
	for i in 2:
		scene.select_tool("whetstone", "磨刀石")
		scene.grid.get_child(i).pressed.emit()
	scene.simulate()
	t.eq(scene.distance.remaining(0), 2, "切换到石座")
	scene.select_tool("salve", "伤药")
	scene.edit(Vector2i(2, 0))
	scene.select_tool("A", "地")
	scene.edit(Vector2i(3, 0))
	scene.simulate()
	t.eq(scene.opening_armor, 12.0, "更长配方待命，原石座按新布局强化")
	scene.toggle("AA")
	scene.simulate()
	t.eq(scene.opening_armor, 0.0, "禁用后休眠")
	scene.walk(0)
	t.eq(scene.distance.remaining(0), 2, "等待不减")
	scene.walk(1)
	scene.walk(1)
	t.eq(scene.distance.remaining(0), 0, "走完才解锁")
	scene.cycle_rank()
	scene.simulate()
	t.check(is_equal_approx(scene.opening_armor, 14.4), "按现有摆法激活负重前行")
	t.eq(scene.distance.remaining(0), 4, "三枚校准一级仍向上取整")
	scene.free()


static func run_duel(t: TestCase) -> void:
	t.begin("开场锁定，真实伤害与资源池，首次有效事件")
	const Duel := preload("res://core/battle/star_duel.gd")
	const U := StatMath.ONE
	var db := ItemDatabase.new()
	db.load_dir()
	var sword := db.get_def(&"shortsword")
	var trial := Trial.new()
	var hits := trial.resolve([_line("BBB"), _line("CCC"), _line("DDD")])
	var duel := Duel.new(hits, 36, 48, sword)
	hits.clear()
	var actor := duel.ctx.sides[0]
	var foe := duel.ctx.sides[1]
	t.eq(duel.effects.heal(5 * U), 0, "满血不触发")
	duel.receive(50 * U)
	t.eq(duel.effects.heal(5 * U), 10 * U, "加成治疗")
	t.eq(duel.effects.heal(5 * U), 5 * U, "第二次治疗")
	t.eq(actor.resources.current(BattleStats.RES_HP), 65 * U, "核对血量")
	t.eq(duel.attack(21 * U, 100 * U), {}, "付不起不出手")
	t.eq(duel.effects.paid(99, U), 0, "非武器不返")
	var dot := DamagePacket.create(DamageTypes.PHYSICAL, U, foe, 0, 1, DamagePacket.Route.DOT)
	duel.effects.strike(dot)
	t.eq(dot.raw, U, "持续伤害不消耗")
	var wrong := DamagePacket.create(DamageTypes.PHYSICAL, U, actor, 0, 1, DamagePacket.Route.ATTACK)
	duel.effects.strike(wrong)
	t.eq(wrong.raw, U, "自身不消耗")
	t.eq(duel.attack(0, 100 * U), {"damage":130 * U,"refund":0}, "免费直击不返耐")
	t.eq(duel.attack(5 * U, 100 * U), {"damage":100 * U,"refund":2 * U}, "首次付费")
	t.eq(duel.attack(5 * U, 100 * U).refund, 0, "仅一次")
	t.eq(actor.resources.current(BattleStats.RES_STAMINA), 12 * U, "净扣耐力")
	t.eq(foe.resources.current(BattleStats.RES_HP), 170 * U, "敌方实际扣血")
	t.check(duel.ctx.log.any(func(e): return e.name == BattleEvent.DAMAGE), "伤害进日志")
	var guard_hits := trial.resolve([_line("BABA")])
	var guarded := Duel.new([{}, guard_hits[0]], 36, 48, sword)
	t.eq(guarded.receive(60 * U), 0, "恰好四成不触发")
	t.eq(guarded.receive(10 * U), StatMath.from_float(10.5), "后续敌伤有效")
	t.eq(guarded.ctx.sides[0].resources.current(BattleStats.RES_ARMOR), StatMath.from_float(1.05), "按实际回血给甲")
	t.eq(guarded.receive(10 * U), 0, "硬撑不可重复")
	var fatal := Duel.new(guard_hits, 36, 48, sword)
	t.eq(fatal.receive(100 * U), 0, "致命伤不复活")
	var combo := Duel.new(trial.resolve([_line("BABB"), _line("BB")]), 36, 48, sword)
	t.eq(combo.receive(75 * U), 18 * U, "额外水与细流")
	t.eq(combo.effects.heal(U), U, "硬撑已用掉细流")


static func frame_endurance(t: TestCase, root: Window) -> void:
	t.begin("试摆实物水地水，试战硬撑及新战重置")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.reset("ruler")
	for i in 3:
		scene.select_tool("whetstone" if i == 1 else "bandage", "试件")
		scene.grid.get_child(i).pressed.emit()
	t.check(scene.status.text.contains("硬撑"), "识别水地水")
	scene.simulate()
	t.check(scene.result.text.contains("硬撑 11.25"), "试战受伤后实际回血")
	scene.simulate()
	t.check(scene.result.text.contains("硬撑 11.25"), "新战重新获得一次")
	scene.free()
