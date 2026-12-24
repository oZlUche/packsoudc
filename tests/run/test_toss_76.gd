extends RefCounted

const TestFight70 = preload("res://tests/run/test_fight_70.gd")
const BrutusRoad = preload("res://core/run/brutus_road.gd")

static func run_card(t: TestCase) -> void:
	t.begin("布鲁图斯03P5 信手投掷及连抛")

	var copy_spec := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(copy_spec).toss = _toss([6], 0)
	var copied_rt := CombatantRuntime.from_spec(copy_spec, 0)
	BrutusBattle.of(copied_rt).toss["layers"] = 5
	t.eq(int(BrutusBattle.of(copy_spec).toss.get("layers", -1)), 0, "开战深拷贝不修改 BrutusBattle.of(spec).toss")

	var empty_hand_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(empty_hand_attacker).toss = _toss([6], 0)
	var empty_hand_target := TestFight70._spec(10 * StatMath.ONE, {})
	var r_empty_hand := TestFight70._run(empty_hand_attacker, empty_hand_target, 20.0)
	t.eq(r_empty_hand.winner, 0, "空手也可投掷并击倒目标")
	t.eq(r_empty_hand.duration, 4 * StatMath.ONE, "空手首投发生在开战 4 秒")
	var no_weapon_fired: Array[int] = []
	t.eq(r_empty_hand.fired, no_weapon_fired, "信手投掷不算武器出手")

	var zero_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(zero_attacker).toss = _toss([6, 6], 0)
	var zero_target := TestFight70._spec(20 * StatMath.ONE, {})
	var r_zero := TestFight70._run(zero_attacker, zero_target, 20.0)
	t.eq(r_zero.winner, 0, "零级连抛仍能逐件投掷")
	t.eq(r_zero.duration, 8 * StatMath.ONE, "零级每次只投一件")

	var chain_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(chain_attacker).toss = _toss([6, 6, 6], 5)
	var chain_target := TestFight70._spec(30 * StatMath.ONE, {})
	var r_chain := TestFight70._run(chain_attacker, chain_target, 20.0)
	t.eq(r_chain.winner, 0, "满级连抛可击倒目标")
	t.eq(r_chain.duration, 8 * StatMath.ONE, "满级连抛最多追加一件且第二件不递归")

	var last_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(last_attacker).toss = _toss([6], 5)
	var last_target := TestFight70._spec(10 * StatMath.ONE, {})
	var r_last := TestFight70._run(last_attacker, last_target, 20.0)
	t.eq(r_last.winner, 0, "末件可正常投出")
	t.eq(r_last.duration, 4 * StatMath.ONE, "末件没有下一件时连抛略过")

	var sort_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(sort_attacker).toss = _toss([9, 3], 0)
	var sort_target := TestFight70._spec(18 * StatMath.ONE, {})
	var r_sort := TestFight70._run(sort_attacker, sort_target, 20.0)
	t.eq(r_sort.winner, 0, "重货先结算可击倒目标")
	t.eq(r_sort.duration, 4 * StatMath.ONE, "重货先于轻货在首轮结算")

	var no_goods_attacker := TestFight70._spec(1000 * StatMath.ONE, {})
	BrutusBattle.of(no_goods_attacker).toss = {"layers": 5, "items": []}
	var no_goods_target := TestFight70._spec(1000 * StatMath.ONE, {})
	var no_goods_ctx := BattleContext.create(
		CombatantRuntime.from_spec(no_goods_attacker, 0),
		CombatantRuntime.from_spec(no_goods_target, 1),
		RandomNumberGenerator.new()
	)
	t.eq(no_goods_ctx.sides[0].role.next_due(no_goods_ctx, no_goods_ctx.sides[0]), -1, "无货时 next_due 返回 -1")
	var r_no_goods := TestFight70._run(no_goods_attacker, no_goods_target, 20.0)
	t.eq(r_no_goods.winner, -1, "无货时不产生投掷伤害")

	var compiled_empty := BrutusRoad.toss_spec(RunState.new(), 5)
	t.check(compiled_empty is Dictionary, "无货 compile 返回字典")
	var compiled_items: Array = compiled_empty.get("items", [])
	t.eq(compiled_items.size(), 0, "无货 compile 快照为空")
	t.eq(int(compiled_empty.get("layers", -1)), 5, "compile 保留连抛层数")

static func _toss(weights: Array, layers: int) -> Dictionary:
	var items: Array = []
	var uid := 1
	for w in weights:
		items.append({"uid": uid, "weight": int(w)})
		uid += 1
	return {"layers": layers, "items": items}


static func run_snapshot_order(t: TestCase) -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var run := RunState.new()
	run.board = GridInventory.new(Vector2i(12, 8))
	var ids := []
	for p in [Vector2i(0,4), Vector2i(5,0), Vector2i.ZERO, Vector2i(5,4)]:
		var ore := ItemInstance.create(db.get_def(&"iron_ore").duplicate(true))
		ore.def.weight = 9 if ids.size() == 3 else 6
		t.check(run.board.place(ore, p), "装入矿石")
		ids.append(ore.uid)
	var snapshot := BrutusRoad.toss_spec(run, 0)
	t.eq(snapshot.items.map(func(entry): return entry.uid), [ids[3],ids[2],ids[1],ids[0]], "重者先，等重按行列")
