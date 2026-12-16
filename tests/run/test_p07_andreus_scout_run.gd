## P07-L1-07 A1 · 安德烈乌斯【藏身】核心（[P07AndreusScoutRun]）：
## 受伤结算里的抵消（余 18 扣 0、余 19 扣 1；格挡 / 护甲先算；全挡不消耗；持续伤害、效果伤害、自己打自己不用它；同一刻多段只抵第一段）；
## 开战规则（开战挂上、写战记、抵消写抵了多少与实际掉血）与账；同包 2×2 的判法（跨包不算、缺格不算、多块只算一次、填一格就没）
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")


static func _fx(v: float) -> int:
	return StatMath.from_float(v)


## 一场：攻方每秒打一下，守方 100 生命、[param stats]；开场结算完，守方 hit_ward = [param ward]
static func _ctx(stats: Dictionary = {}, ward := 18.0) -> BattleContext:
	var ctx := H._battle(P._attacker(1.0), P._defender(stats))
	P._start(ctx)
	ctx.sides[1].hit_ward = _fx(ward)
	return ctx


static func _hit(ctx: BattleContext, amount: float, route: int = DamagePacket.Route.ATTACK, from := 0) -> int:
	return StatMath.to_int(DamageResolver.deal(ctx, ctx.sides[1], _fx(amount), DamageTypes.PHYSICAL, from, 7, route))


static func _last_damage(ctx: BattleContext, side: int) -> BattleEvent:
	for i in range(ctx.log.size() - 1, -1, -1):
		var e := ctx.log[i] as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == side:
			return e
	return null


static func run_resolver(t: TestCase) -> void:
	t.begin("P07-L1-07 A1 · 受伤结算：对方第一次直接命中过完格挡与护甲仍要扣的生命，最多抵消 18；用一次就没；全挡、持续伤、效果伤、自伤都不用它")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx()
	t.eq([_hit(ctx, 18.0), P._hp(ctx, 1), ctx.sides[1].hit_ward], [0, 100, 0], "余伤 18：扣 0，抵消用掉")
	var e := _last_damage(ctx, 1)
	t.eq([e.get_int(&"warded"), e.get_int(&"amount"), e.get_int(&"raw")], [_fx(18.0), 0, _fx(18.0)], "伤害事件写抵消 18、实际 0")
	t.eq([_hit(ctx, 18.0), P._hp(ctx, 1)], [18, 82], "第二下照扣 18")
	ctx = _ctx()
	t.eq([_hit(ctx, 19.0), P._hp(ctx, 1), ctx.sides[1].hit_ward], [1, 99, 0], "余伤 19：扣 1")
	ctx = _ctx()
	t.eq([_hit(ctx, 5.0), P._hp(ctx, 1), ctx.sides[1].hit_ward, _hit(ctx, 5.0), P._hp(ctx, 1)], [0, 100, 0, 5, 95], "一下 5：抵 5 就用掉（剩下的 13 不留到下一下）")
	ctx = _ctx({"max_armor": 30.0})
	t.eq([_hit(ctx, 20.0), P._hp(ctx, 1), ctx.sides[1].hit_ward], [0, 100, _fx(18.0)], "护甲全吸住：没掉血，不用掉")
	t.eq([_hit(ctx, 20.0), P._hp(ctx, 1), ctx.sides[1].hit_ward], [0, 100, 0], "护甲剩 10、余 10 落血：抵消 10，用掉")
	e = _last_damage(ctx, 1)
	t.eq([e.get_int(&"absorbed"), e.get_int(&"warded")], [_fx(10.0), _fx(10.0)], "先护甲 10、再抵消 10")
	ctx = _ctx({"block": 5.0})
	t.eq([_hit(ctx, 20.0), P._hp(ctx, 1)], [0, 100], "格挡 5：余 15 全抵")
	t.eq(_last_damage(ctx, 1).get_int(&"block"), _fx(5.0), "格挡照先算")
	ctx = _ctx({"block": 5.0})
	t.eq([_hit(ctx, 4.0), ctx.sides[1].hit_ward, _hit(ctx, 30.0), P._hp(ctx, 1)], [0, _fx(18.0), 7, 93], "格挡全挡（4 ≤ 5）不用掉；下一下 30 − 5 − 18 = 7")
	ctx = _ctx()
	t.eq([_hit(ctx, 3.0, DamagePacket.Route.DOT, -1), P._hp(ctx, 1), ctx.sides[1].hit_ward], [3, 97, _fx(18.0)], "持续伤害照扣、不用掉")
	t.eq([_hit(ctx, 3.0, DamagePacket.Route.EFFECT), P._hp(ctx, 1), ctx.sides[1].hit_ward], [3, 94, _fx(18.0)], "效果伤害（不是直接命中）照扣、不用掉")
	t.eq([_hit(ctx, 3.0, DamagePacket.Route.ATTACK, 1), P._hp(ctx, 1), ctx.sides[1].hit_ward], [3, 91, _fx(18.0)], "自己那边打的不算")
	t.eq([_hit(ctx, 15.0), P._hp(ctx, 1)], [0, 91], "之后对方第一下直接命中：抵消")
	ctx = _ctx()
	var segs := [_hit(ctx, 7.0), _hit(ctx, 7.0), _hit(ctx, 7.0)]
	t.eq([segs, P._hp(ctx, 1)], [[0, 7, 7], 86], "同一刻三段：只抵第一段，后两段照扣")
	ctx = _ctx({}, 0.0)
	t.eq([_hit(ctx, 15.0), P._hp(ctx, 1)], [15, 85], "没有藏身：照扣")


static func run_rule(t: TestCase) -> void:
	t.begin("P07-L1-07 A1 · 开战规则：开战给 18、写一句留着空位；对方一下 20 → 抵 18、实际掉 2，写抵了多少；账照战记算")
	DamageTypes.reset_to_builtins()
	var def := P._defender()
	def.set_rules.append(P07AndreusScoutRun.rule(18.0, 3, Vector2i(1, 0)))
	var ctx := H._battle(P._attacker(20.0), def)
	P._start(ctx)
	t.eq(ctx.sides[1].hit_ward, _fx(18.0), "开战：给 18")
	H._advance_to(ctx, 2.5)
	t.eq(P._hp(ctx, 1), 100 - 2 - 20, "第一下 20 抵 18 掉 2，第二下照扣 20")
	var res := BattleResult.new()
	for ev in ctx.log:
		res.log.append(ev)
	var lines: Array = []
	for ev in ctx.log:
		var be := ev as BattleEvent
		if be.name == BattleEvent.EFFECT_RESOLVED and P07AndreusScoutRunText.handles(be.payload):
			lines.append([be.side, String(be.payload.get("act", "")), int(be.payload.get("warded", be.payload.get("cap", 0))), int(be.payload.get("lost", -1))])
	t.eq(lines, [[1, P07AndreusScoutRunText.A_READY, _fx(18.0), -1], [1, P07AndreusScoutRunText.A_USED, _fx(18.0), _fx(2.0)]], "战记两条：开战留空、抵消 18 实际 2")
	t.eq(P07AndreusScoutRunText.log_text(ctx.log.filter(func(x: BattleEvent) -> bool: return x.name == BattleEvent.EFFECT_RESOLVED and P07AndreusScoutRunText.handles(x.payload))[1].payload),
		P07AndreusScoutRunText.tx("l_used") % ["18", "2"], "战记句：抵消 18、实际掉血 2")


static func run_blocks(t: TestCase) -> void:
	t.begin("P07-L1-07 A1 · 同包 2×2：两只 3×3 包空着各四处（多块只算一次）、跨包的另列不算；包里放一件 1×1 占中间 → 没有单包 2×2")
	var db := ItemDatabase.new()
	db.load_dir()
	var bag := db.get_def(&"bag_leather")     # 安德烈乌斯开局那两只 3×3
	var small := db.get_def(&"bandage")
	if bag == null or small == null:
		t.check(false, "有 3×3 的包和 1×1 的东西")
		return
	var b := GridInventory.new(Vector2i(7, 4), 0, true)
	var left := ItemInstance.create(bag)
	var right := ItemInstance.create(bag)
	t.check(b.place(left, Vector2i(0, 0), 0) and b.place(right, Vector2i(3, 0), 0), "左右两只 3×3 包")
	var sp := P07AndreusScoutRun.spots(b).map(func(x: Dictionary) -> Array: return [int(x["bag"]), x["at"]])
	t.eq(sp, [[left.uid, Vector2i(0, 0)], [left.uid, Vector2i(1, 0)], [left.uid, Vector2i(0, 1)], [left.uid, Vector2i(1, 1)],
		[right.uid, Vector2i(3, 0)], [right.uid, Vector2i(4, 0)], [right.uid, Vector2i(3, 1)], [right.uid, Vector2i(4, 1)]], "空包：每只四处，按包再按行列")
	t.eq(P07AndreusScoutRun.cross_spots(b), [Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i], "跨包的两处另列")
	t.eq(P07AndreusScoutRun.board_why(b), "", "有：生效（只算一次）")
	var a1 := ItemInstance.create(small)
	var a2 := ItemInstance.create(small)
	t.check(b.place(a1, Vector2i(1, 1), 0) and b.place(a2, Vector2i(4, 1), 0), "两只包正中各放一件 1×1")
	t.eq([P07AndreusScoutRun.spots(b), P07AndreusScoutRun.board_why(b)], [[], P07AndreusScoutRun.W_CROSS], "四处都占了一格：单包没有，只剩跨包那两处 → 写「跨包不算」")
	b.remove(a2.uid)
	t.check(b.place(a2, Vector2i(5, 1), 0), "右包那件挪到右边一列")
	t.eq(P07AndreusScoutRun.spots(b).map(func(x: Dictionary) -> Array: return [int(x["bag"]), x["at"]]), [[right.uid, Vector2i(3, 0)], [right.uid, Vector2i(3, 1)]], "右包空出两处")
	b.remove(a2.uid)
	t.check(b.place(a2, Vector2i(3, 1), 0), "右包那件挪回左列中间")
	t.eq(P07AndreusScoutRun.spots(b).map(func(x: Dictionary) -> Array: return [int(x["bag"]), x["at"]]), [[right.uid, Vector2i(4, 0)], [right.uid, Vector2i(4, 1)]], "右包剩右两列")
	b.remove(a2.uid)
	t.check(b.place(a2, Vector2i(4, 1), 0), "右包那件放回中间")
	b.remove(a1.uid)
	t.eq([P07AndreusScoutRun.board_why(b), P07AndreusScoutRun.spots(b).size()], ["", 4], "左包中间那件拿走：左包又有四处")


static func run_why(t: TestCase) -> void:
	t.begin("P07-L1-07 A1 · 本局：没拿藏身 / 改信暂停 / 没空位 / 只有跨包的各写原因，规则都不挂；拿了且有空位才挂")
	t.eq(P07AndreusScoutRun.why(null), P07AndreusScoutRun.W_NOT_HELD, "没有这一局：没拿")
	t.check(P07AndreusScoutRun.rule_for(null) == null, "不挂规则")
	t.check(P07FaithlessRun.WIRED.has(P07AndreusScoutRun.HIDE), "无信专属牌位上能拿到藏身")
	t.eq([P07FaithlessRun.card_name(P07AndreusScoutRun.HIDE) != "c_01P3", P07FaithlessRun.card_rules(P07AndreusScoutRun.HIDE) != "r_01P3"], [true, true], "牌名与说明有字")
