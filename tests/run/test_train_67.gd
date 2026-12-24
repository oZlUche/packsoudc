extends RefCounted

const Train := preload("res://core/battle/gear_train.gd")
const A := preload("res://tests/battle/test_p04_call.gd")
const D := preload("res://tests/run/test_drive_65.gd")


static func run_card(t: TestCase) -> void:
	for level in 5:
		var result := _fight(level, 1)
		t.eq(result.hits, 3, "左件与两个外接件各一次")
		t.eq(result.spent, 8, "匣外两次各四耐，不吃精调")
		# 白齿轮传出 50%，两件面板均 100，第二件另乘 80%。
		var factor := 1.0 + 0.15 * level
		t.eq(result.damage, StatMath.from_float(90.0 * factor), "增幅只乘一次 %d" % level)
	t.eq(_fight(0, 0).hits, 2, "无齿轮组普通件不转出")
	t.eq(_fight(0, 1, 3).hits, 2, "前件失付不再向后转")
	t.eq(_fight(0, 1, 20, false).hits, 1, "未选传动")
	var graph := {}
	for i in 6:
		graph[i] = {"pos": Vector2i(i, 0), "relay": [0.0, 0.5, 0.9, 0.9, 0.0, 0.0][i],
			"edges": [[1, 2], [2, 4], [3, 1], [2, 4], [5], [4]][i]}
	var results := {}
	Train.send({"network": graph, "cogs": 1}, [0] as Array[int], 1.0, func(uid: int, power: float) -> bool:
		t.check(not results.has(uid), "环路和汇合不重入")
		results[uid] = power
		return true)
	t.eq(results.size(), 2, "只发动两个普通件")
	t.check(is_equal_approx(results.get(4, 0.0), 0.81), "长路强于弱短路")
	t.check(is_equal_approx(results.get(5, 0.0), 0.648), "按胜出路径继续")


static func _fight(level: int, cogs: int, stamina := 20, active := true, branch := "") -> Dictionary:
	var gear := A._def(&"brass_gear", [])
	gear.rarity = 0
	var weapon := D._dmg_callee([A._stamina(4.0)], 20.0)
	weapon.combat.base_stats[BattleStats.DAMAGE] = 100.0
	var left := A._def(&"left", [A._rule(OnSchedule.new(), 20.0, [A._hit(0.0)])])
	var row := A._row([D._driver(), left, gear, weapon, weapon])
	var ctx := A._ctx(row.board)
	var me := ctx.sides[0] as CombatantRuntime
	var foe := ctx.sides[1] as CombatantRuntime
	var spec := CombatantSpec.new()
	MechanistBattle.of(spec).cards = {"train": int(active), "shift": 1, "cogs": cogs, "amplify": level}
	if not branch.is_empty():
		MechanistBattle.of(spec).cards[branch] = 1
	Train.prepare(row.board, [row.uids[0], row.uids[1]] as Array[int], spec)
	MechanistBattle.of(me).cards = MechanistBattle.of(spec).cards
	MechanistBattle.of(me).discount = 24
	MechanistBattle.of(me).drives[row.uids[0]] = [row.uids[1]]
	A._put(ctx, BattleStats.RES_STAMINA, stamina)
	var hp := foe.resources.current(BattleStats.RES_HP)
	A._run(ctx, 2.1)
	return {"hits": ctx.calls.size(), "spent": stamina - A._cur(ctx),
		"damage": hp - foe.resources.current(BattleStats.RES_HP)}
