## MARCUS-02（docs/collaboration/推进/发布/2026-12-23-内容第六批.md#marcus-02）：马库斯盾阵六张牌。
## 守纪 9 → 13 与保底；阵首连通与断链；列阵按阶；盾墙按邻盾数、共边去重、方阵；盾后列兵补原生圈；交叉掩护；
## 守住阵线储备、满储释放、提前释放、不耗耐不连锁；其他角色、双盾敌人不受影响；选牌入池；存读一致。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")
const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const ONE := 10_000


static func _pts(v: Variant) -> int:
	return roundi(float(v) / ONE)


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", [])


## 一块空棋盘，军功牌放在 [param pin]，按 [param honor] 记军功
static func _board(c: TestSupport.Content, pin: Vector2i, honor := 0, size := Vector2i(10, 6)) -> Array:
	var g := GridInventory.new(size, 1, false)
	var m := ItemInstance.create(c.items.get_def(&"legion_phalera"))
	g.place(m, pin, 0)
	if honor > 0:
		GrowthProfile.add_honor(m, honor)
	return [g, m]


static func _put(c: TestSupport.Content, g: GridInventory, id: StringName, at: Vector2i) -> int:
	var it := ItemInstance.create(c.items.get_def(id))
	return it.uid if g.place(it, at, 0) else -1


## 编译 + 盾阵 + 协防（马库斯本人那一条路），返回 [spec, 格挡（整点）]
static func _marcus(g: GridInventory, ranks: Dictionary) -> Array:
	var spec := BattleCompiler.compile_board(g)
	MarcusShieldArray.apply(g, spec, ranks)
	spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec), MarcusBattle.heads_of(spec))
	return [spec, CombatantRuntime.from_spec(spec, 0).stat_int(BattleStats.BLOCK)]


static func _own_block(spec: CombatantSpec, uid: int) -> float:
	return StatMath.to_float(spec.item_of(uid).stats.total_of(BattleStats.BLOCK))


static func run_discipline_table(t: TestCase) -> void:
	t.begin("MARCUS-02 · 守纪对照表（设计稿）：一面贴牌时 5 → 6、5+5 → 9、5+5+5 → 13；没有贴牌回到协防；天生 14 压过、天生 11 被 14 压过")
	var rows := [
		[[5], 5, 6], [[5, 5], 7, 9], [[5, 5, 5], 9, 13],
	]
	for row in rows:
		var shields: Array = []
		for i in (row[0] as Array).size():
			shields.append({"uid": 2 + i, "value": int(row[0][i]) * ONE})
		var plain := G.compute({"on": true, "shields": shields})
		var disc := G.compute({"on": true, "shields": shields, "discipline": {2: true}})
		t.eq([_pts(plain["win"]), _pts(disc["win"])], [row[1], row[2]], "%s：协防 %d，守纪 %d" % [row[0], row[1], row[2]])
	var mixed := [{"uid": 2, "value": 10 * ONE}, {"uid": 3, "value": 5 * ONE}]
	t.eq(_pts(G.compute({"on": true, "shields": mixed, "others": [{"uid": 0, "value": 14 * ONE}], "discipline": {3: true}})["win"]), 14, "10、5 对天生 14：14")
	t.eq(_pts(G.compute({"on": true, "shields": mixed, "others": [{"uid": 0, "value": 11 * ONE}], "discipline": {3: true}})["win"]), 14, "10、5 对天生 11，副盾 80%%：14")
	var off := G.compute({"on": true, "shields": [{"uid": 2, "value": 5 * ONE}, {"uid": 3, "value": 5 * ONE}], "discipline": {9: true}})
	t.eq([_pts(off["win"]), int(off["pct"])], [7, 40], "阵首不在盾组里（失效 / 不参战）：回到 40%")
	var floor_pick := G.compute({"on": true, "shields": [{"uid": 2, "value": 5 * ONE}], "discipline": {2: true}})
	t.eq([bool(floor_pick.get("floored", false)), int(floor_pick["win_uid"])], [true, 2], "单盾 6 来自 120%% 保底，生效编号是那面贴牌盾")
	var not_on := G.compute({"on": false, "shields": [{"uid": 2, "value": 5 * ONE}, {"uid": 3, "value": 5 * ONE}], "discipline": {2: true}})
	t.eq(_pts(not_on["win"]), 5, "其他角色（协防关）：守纪数据也不起作用，仍只取最高 5")


static func run_discipline_board(t: TestCase) -> void:
	t.begin("MARCUS-02 · 真实圆盾：三面排成一行、第一面贴牌，拿守纪格挡 9 → 13；挪开贴牌盾回到 9")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	var a := _put(c, g, &"round_shield", Vector2i(1, 0))
	_put(c, g, &"round_shield", Vector2i(3, 0))
	_put(c, g, &"round_shield", Vector2i(5, 0))
	t.eq([_marcus(g, {})[1], _marcus(g, {"discipline": 1})[1]], [9, 13], "协防 9，守纪 13")
	var moved := g.get_item(a)
	g.remove(a)
	t.check(g.place(moved, Vector2i(1, 3), 0), "贴牌盾挪到不贴牌的地方")
	t.eq(_marcus(g, {"discipline": 1})[1], 9, "没有贴牌盾：回到协防 9")


static func run_formation(t: TestCase) -> void:
	t.begin("MARCUS-02 · 阵：阵首沿共边连通；抽走中间的盾后段立刻断开；对角不传；双阵首各自连")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	var a := _put(c, g, &"round_shield", Vector2i(1, 0))
	var mid := _put(c, g, &"round_shield", Vector2i(3, 0))
	var tail := _put(c, g, &"round_shield", Vector2i(5, 0))
	var diag := _put(c, g, &"round_shield", Vector2i(7, 2))
	var spec := BattleCompiler.compile_board(g)
	var form := MarcusShieldArray.formation(g, spec)
	t.eq([form.has(a), form.has(mid), form.has(tail), form.has(diag)], [true, true, true, false], "一行三面连上；对角那面不传")
	g.remove(mid)
	spec = BattleCompiler.compile_board(g)
	form = MarcusShieldArray.formation(g, spec)
	t.eq([form.has(a), form.has(tail)], [true, false], "抽走中间：后段断开")
	var b2 := _board(c, Vector2i(2, 2))
	var g2: GridInventory = b2[0]
	var up := _put(c, g2, &"round_shield", Vector2i(2, 0))
	var down := _put(c, g2, &"round_shield", Vector2i(2, 3))
	var spec2 := BattleCompiler.compile_board(g2)
	var heads := MarcusShieldArray.heads(g2, spec2)
	t.eq([heads.has(up), heads.has(down), heads.size()], [true, true, 2], "上下各一面：两个阵首")


static func run_array(t: TestCase) -> void:
	t.begin("MARCUS-02 · 列阵：铜阶圈内盾 +1，复选再 +0.5；守纪连上的阵也算圈内，断链后圈外那面失去")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	var a := _put(c, g, &"round_shield", Vector2i(1, 0))
	var mid := _put(c, g, &"round_shield", Vector2i(3, 0))
	var tail := _put(c, g, &"round_shield", Vector2i(5, 0))
	var s1: CombatantSpec = _marcus(g, {"array": 1})[0]
	t.eq([_own_block(s1, a), _own_block(s1, mid), _own_block(s1, tail)], [6.0, 5.0, 5.0], "没有守纪：只有圈内那面 +1")
	var s2: CombatantSpec = _marcus(g, {"array": 2})[0]
	t.eq(_own_block(s2, a), 6.5, "复选：+1.5")
	var s3: CombatantSpec = _marcus(g, {"array": 1, "discipline": 1})[0]
	t.eq([_own_block(s3, a), _own_block(s3, mid), _own_block(s3, tail)], [6.0, 6.0, 6.0], "有守纪：连上的三面都 +1")
	g.remove(mid)
	var s4: CombatantSpec = _marcus(g, {"array": 1, "discipline": 1})[0]
	t.eq([_own_block(s4, a), _own_block(s4, tail)], [6.0, 5.0], "抽走中间：尾盾失去列阵")
	t.eq([MarcusShieldArray.array_block(0, 1), MarcusShieldArray.array_block(1, 1), MarcusShieldArray.array_block(2, 1), MarcusShieldArray.array_block(3, 1), MarcusShieldArray.array_block(4, 1)], [1.0, 1.0, 1.5, 2.0, 2.5], "铜至桂冠 1／1／1.5／2／2.5")
	var b2 := _board(c, Vector2i(0, 1), 8)
	var gold: GridInventory = b2[0]
	var near := _put(c, gold, &"round_shield", Vector2i(1, 0))
	var s5: CombatantSpec = _marcus(gold, {"array": 1})[0]
	t.eq(_own_block(s5, near), 6.5, "金阶：+1.5")


static func run_wall(t: TestCase) -> void:
	t.begin("MARCUS-02 · 盾墙：一行四面邻盾 1、2、2、1；方阵各 2；两面 2×2 共两格边只算一面；没有守纪不生效")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	var ids: Array[int] = []
	for x in [1, 3, 5, 7]:
		ids.append(_put(c, g, &"round_shield", Vector2i(x, 0)))
	var spec := BattleCompiler.compile_board(g)
	var form := MarcusShieldArray.formation(g, spec)
	t.eq(ids.map(func(u: int) -> int: return MarcusShieldArray.neighbors_in(g, u, form)), [1, 2, 2, 1], "一行：1、2、2、1（每对共两格边仍只计一次）")
	var s1: CombatantSpec = _marcus(g, {"discipline": 1, "wall": 1})[0]
	t.eq(ids.map(func(u: int) -> float: return _own_block(s1, u)), [5.5, 6.0, 6.0, 5.5], "盾墙一次：+10% × 邻盾数")
	var s2: CombatantSpec = _marcus(g, {"wall": 2})[0]
	t.eq(ids.map(func(u: int) -> float: return _own_block(s2, u)), [5.0, 5.0, 5.0, 5.0], "没有守纪：盾墙不生效")
	var b2 := _board(c, Vector2i(0, 1))
	var sq: GridInventory = b2[0]
	var q: Array[int] = []
	for at in [Vector2i(1, 0), Vector2i(3, 0), Vector2i(1, 2), Vector2i(3, 2)]:
		q.append(_put(c, sq, &"round_shield", at))
	var sqs := BattleCompiler.compile_board(sq)
	var qf := MarcusShieldArray.formation(sq, sqs)
	t.eq(q.map(func(u: int) -> int: return MarcusShieldArray.neighbors_in(sq, u, qf)), [2, 2, 2, 2], "方阵：各 2")
	var s3: CombatantSpec = _marcus(sq, {"discipline": 1, "wall": 1, "array": 1})[0]
	t.eq(_own_block(s3, q[0]), 7.0, "盾墙 20% 只乘盾自己的 5，再加列阵 1：7")


static func run_rearguard_cross(t: TestCase) -> void:
	t.begin("MARCUS-02 · 盾后列兵：与阵内盾共边、在圈外的武器补拿当前阶原生圈；交叉掩护：对侧是武器或盾时本侧武器 +15%，同件只计一次")
	var c := _c()
	var b := _board(c, Vector2i(0, 1), 3)
	var g: GridInventory = b[0]
	_put(c, g, &"round_shield", Vector2i(1, 0))
	var sword := _put(c, g, &"shortsword", Vector2i(3, 0))
	var base := BattleCompiler.compile_board(g)
	var dmg0 := base.item_of(sword).stats.total_of(BattleStats.DAMAGE)
	var no: CombatantSpec = _marcus(g, {"discipline": 1})[0]
	var yes: CombatantSpec = _marcus(g, {"discipline": 1, "rearguard": 1})[0]
	t.eq(no.item_of(sword).stats.total_of(BattleStats.DAMAGE), dmg0, "只有守纪：圈外短剑不变")
	t.eq(StatMath.to_float(yes.item_of(sword).stats.total_of(BattleStats.DAMAGE)), StatMath.to_float(StatMath.mul(dmg0, StatMath.from_percent(105))), "盾后列兵：银阶 +5%% 伤害")
	var no_disc: CombatantSpec = _marcus(g, {"rearguard": 1})[0]
	t.eq(no_disc.item_of(sword).stats.total_of(BattleStats.DAMAGE), dmg0, "没有守纪：盾后列兵不生效")

	var b2 := _board(c, Vector2i(2, 1))
	var x: GridInventory = b2[0]
	var left := _put(c, x, &"knife", Vector2i(1, 0))
	var right := _put(c, x, &"knife", Vector2i(3, 0))
	var cs := BattleCompiler.compile_board(x)
	var cross := MarcusShieldArray.cross_targets(x, cs)
	t.eq([cross.has(left), cross.has(right)], [true, true], "左右都是匕首：两把都受益")
	var d_left := cs.item_of(left).stats.total_of(BattleStats.DAMAGE)
	var cs2: CombatantSpec = _marcus(x, {"cover": 1})[0]
	t.eq(cs2.item_of(left).stats.total_of(BattleStats.DAMAGE), StatMath.mul(d_left, StatMath.from_percent(115)), "+15%%，只加一次")
	var b3 := _board(c, Vector2i(2, 2))
	var y: GridInventory = b3[0]
	var w := _put(c, y, &"knife", Vector2i(2, 3))
	var sh := _put(c, y, &"round_shield", Vector2i(2, 0))
	var ys := BattleCompiler.compile_board(y)
	var yc := MarcusShieldArray.cross_targets(y, ys)
	t.eq([yc.has(w), yc.has(sh)], [true, false], "下武器、上盾：只有武器受益")
	y.remove(sh)
	t.eq(MarcusShieldArray.cross_targets(y, BattleCompiler.compile_board(y)).size(), 0, "对侧空着：不受益")


static func _gun(amount: float) -> CombatantSpec:
	return P._attacker(amount)


static func run_line(t: TestCase) -> void:
	t.begin("MARCUS-02 · 守住阵线：每次实际格挡储 40%，储到有效格挡 200% 自动释放一次普通物理；不耗耐、这一下不再储；庇护不储")
	var defender := H._spec(100.0, [H._compiled(2, "round_shield", {"block": 5.0})])
	MarcusBattle.of(defender).line = true
	var ctx := H._battle(_gun(10.0), defender)
	P._start(ctx)
	var me := ctx.sides[1]
	H._advance_to(ctx, 1.5)
	t.eq(StatMath.to_float(MarcusBattle.of(me).stored), 2.0, "第一下挡 5：储 2")
	H._advance_to(ctx, 4.5)
	t.eq(StatMath.to_float(MarcusBattle.of(me).stored), 8.0, "四下：储 8（还没到 10）")
	var foe_hp := ctx.sides[0].resources.current(BattleStats.RES_HP)
	H._advance_to(ctx, 5.5)
	t.eq(MarcusBattle.of(me).stored, 0, "第五下储到 10：释放并清空")
	var released := 0
	var count := 0
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and String(ev.payload.get("origin", "")) == MarcusBattle.LINE_ORIGIN:
			released = StatMath.to_int(int(ev.payload.get("amount", 0)))
			count += 1
	t.eq([count, released], [1, 10], "放出一次 10 点")
	t.eq(foe_hp - ctx.sides[0].resources.current(BattleStats.RES_HP), StatMath.from_float(10.0), "对手掉 10")
	var plain := H._spec(100.0, [H._compiled(2, "round_shield", {"block": 5.0})])
	var ctx2 := H._battle(_gun(10.0), plain)
	P._start(ctx2)
	H._advance_to(ctx2, 4.5)
	t.eq(MarcusBattle.of(ctx2.sides[1]).stored, 0, "没拿牌：不储")
	var aeg := H._spec(100.0, [H._compiled(2, "charm", {"aegis": 5.0})])
	MarcusBattle.of(aeg).line = true
	var ctx3 := H._battle(_gun(10.0), aeg)
	P._start(ctx3)
	H._advance_to(ctx3, 2.5)
	t.eq(MarcusBattle.of(ctx3.sides[1]).stored, 0, "庇护挡下的不储")


## 自己每秒出手一次、对手每秒打 10；打到 [param until] 秒，返回 [释放次数, 剩余储备]
static func _early(tags: Array[StringName], until: float) -> Array:
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	var sword := H._compiled(3, "sword", {}, [H._rule(OnSchedule.new(), cd, [P._hit(1.0)])])
	sword.tags = tags
	var me_spec := H._spec(100.0, [H._compiled(2, "round_shield", {"block": 5.0}), sword])
	MarcusBattle.of(me_spec).line = true
	var ctx := H._battle(me_spec, P._attacker(10.0))
	P._start(ctx)
	H._advance_to(ctx, until)
	var count := 0
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and String(ev.payload.get("origin", "")) == MarcusBattle.LINE_ORIGIN:
			count += 1
	return [count, StatMath.to_float(MarcusBattle.of(ctx.sides[0]).stored)]


static func run_line_early(t: TestCase) -> void:
	t.begin("MARCUS-02 · 守住阵线：储备没满时，自己下一次武器自主出手命中就提前释放；不是武器的出手不释放")
	var weapon: Array[StringName] = [&"weapon"]
	var none: Array[StringName] = []
	t.eq(_early(weapon, 1.5), [0, 2.0], "1 秒：先出剑（没储备），再挨一下储 2")
	t.eq(_early(weapon, 2.5), [1, 2.0], "2 秒那一剑命中：放掉 2；同一秒再挨一下又储 2")
	t.eq(_early(none, 2.5), [0, 4.0], "同样的出手但不是武器：不放，继续储到 4")
	var ctx := H._battle(H._spec(100.0, []), H._spec(100.0, []))
	MarcusBattle.of(ctx.sides[0]).line = true
	MarcusBattle.of(ctx.sides[0]).stored = 3 * ONE
	DamageResolver.deal(ctx, ctx.sides[1], ONE, DamageTypes.PHYSICAL, 0, 3, DamagePacket.Route.ATTACK)
	t.eq(MarcusBattle.of(ctx.sides[0]).stored, 3 * ONE, "没有标自主的攻击（接力的额外发动等）：不放")


static func _run_with(cards: Dictionary, character: StringName = &"marcus") -> RunState:
	var run := RunState.new()
	run.character_id = character
	var lv := LevelModule.new()
	for k in cards:
		lv.taken[k] = cards[k]
	run.modules[LevelModule.ID] = lv
	return run


static func run_role_rules(t: TestCase) -> void:
	t.begin("MARCUS-02 · 选了牌才接：马库斯持牌接上；别的角色持同样的牌不接；双盾敌人不挂协防、仍只取最高")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	var a := _put(c, g, &"round_shield", Vector2i(1, 0))
	_put(c, g, &"round_shield", Vector2i(3, 0))
	var run := _run_with({"card_marcus_discipline": 1, "card_marcus_line": 1})
	run.board = g
	var spec := BattleCompiler.compile_board(g)
	RoleRun.of(run).compile(run, spec)
	t.eq([MarcusBattle.heads_of(spec).has(a), MarcusBattle.of(spec).line], [true, true], "马库斯：守纪阵首、守住阵线都接上")
	var other := _run_with({"card_marcus_discipline": 1, "card_marcus_line": 1}, &"brutus")
	other.board = g
	var spec2 := BattleCompiler.compile_board(g)
	RoleRun.of(other).compile(other, spec2)
	t.eq([MarcusBattle.heads_of(spec2).is_empty(), spec2.role is MarcusBattle], [true, false], "布鲁图斯：不接")
	var enemy := BattleCompiler.compile_board(g)
	var rt := CombatantRuntime.from_spec(enemy, 1)
	t.eq([rt.block_rule.is_valid(), rt.stat_int(BattleStats.BLOCK)], [false, 5], "敌方双盾：原规则 5")


static func run_cards(t: TestCase) -> void:
	t.begin("MARCUS-02 · 六张牌入池：守纪、守住阵线、交叉掩护、盾后列兵是质变（盾后列兵要守纪）；列阵、盾墙是普通专属（盾墙要守纪）")
	var rules := LevelRules.load_rules()
	for id in [&"card_marcus_discipline", &"card_marcus_line", &"card_marcus_cover", &"card_marcus_rearguard"]:
		t.check(rules.is_qual(id), "%s 是质变" % id)
	for id in [&"card_marcus_array", &"card_marcus_wall"]:
		t.check(not rules.is_qual(id) and not rules.card(id).is_empty(), "%s 是普通专属" % id)
	t.eq([String(rules.card(&"card_marcus_rearguard").get("after", "")), String(rules.card(&"card_marcus_wall").get("after", ""))],
		["card_marcus_discipline", "card_marcus_discipline"], "盾后列兵、盾墙都要守纪")
	var c := _c()
	for id in ["card_marcus_discipline", "card_marcus_line", "card_marcus_cover", "card_marcus_rearguard", "card_marcus_array", "card_marcus_wall"]:
		t.check(ResourceLoader.exists("res://data/run_buffs/%s.tres" % id), "%s 有牌面资源" % id)
	t.check(c != null, "内容可读")


static func run_save(t: TestCase) -> void:
	t.begin("MARCUS-02 · 存读：牌数随等级记录读回，同一摆法开战结果一样（阵与储备不进存档，每场按摆法重算、从 0 储）")
	var c := _c()
	var b := _board(c, Vector2i(0, 1))
	var g: GridInventory = b[0]
	for x in [1, 3, 5]:
		_put(c, g, &"round_shield", Vector2i(x, 0))
	var run := _run_with({"card_marcus_discipline": 1, "card_marcus_array": 2, "card_marcus_wall": 1})
	run.board = g
	var lv := LevelModule.of(run)
	var back := LevelModule.new()
	back.restore(lv.to_dict())
	var run2 := RunState.new()
	run2.character_id = &"marcus"
	run2.modules[LevelModule.ID] = back
	run2.board = g
	var got: Array = []
	for r in [run, run2]:
		var spec := BattleCompiler.compile_board(g)
		RoleRun.of(r).compile(r, spec)
		spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec), MarcusBattle.heads_of(spec))
		var rt := CombatantRuntime.from_spec(spec, 0)
		got.append([rt.stat(BattleStats.BLOCK), MarcusBattle.of(rt).stored])
	t.eq(got[1], got[0], "读回后格挡一样（%s）" % [got[0]])


const L := preload("res://tests/run/test_live_marcus_01.gd")


## 马库斯：军功牌 (0,1)，圆盾从 (1,0) 起排一行（第一面贴牌），短剑竖放在盾后
static func _kit(c: TestSupport.Content, shields: int, ranks: Dictionary, honor := 0) -> CombatantSpec:
	var g: GridInventory = _board(c, Vector2i(0, 1), honor, Vector2i(10, 4))[0]
	for i in shields:
		g.place(ItemInstance.create(c.items.get_def(&"round_shield")), Vector2i(1 + 2 * i, 0), 0)
	g.place(ItemInstance.create(c.items.get_def(&"shortsword")), Vector2i(1 + 2 * shields, 0), 0)
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(L.PLAYER_HP)
	MarcusShieldArray.apply(g, spec, ranks)
	spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec), MarcusBattle.heads_of(spec))
	return spec


## 同一套配置只打一遍：两组对照里不拿牌的那几列是同一批仗
static var _scores := {}
## 对手只生成一次：每套配置面对的是同一批（种子只看敌人和场次），生成一个比打一场贵得多
static var _foes := {}


static func _foe_of(c: TestSupport.Content, id: String, i: int) -> CombatantSpec:
	var key := "%s:%d" % [id, i]
	if not _foes.has(key):
		_foes[key] = L._foe(c, id, 300 + i)
	return _foes[key]


static func _score(c: TestSupport.Content, shields: int, ranks: Dictionary, honor := 0) -> Dictionary:
	var key := [shields, ranks, honor]
	if _scores.has(key):
		return _scores[key]
	var out := {}
	var me := _kit(c, shields, ranks, honor)
	for id in L.FOES:
		var wins := 0
		var clean := 0
		for i in L.FIGHTS:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5000 + i
			var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0),
				CombatantRuntime.from_spec(_foe_of(c, id, i), 1), rng)
			ctx.overtime = OvertimeRules.or_default(null)
			var r := BattleSim.run_context(ctx)
			if r.winner == 0:
				wins += 1
				if L._taken(r) <= 0:
					clean += 1
		out[id] = [wins, clean]
	_scores[key] = out
	return out


static func run_balance(t: TestCase) -> void:
	t.begin("MARCUS-02 · 第一张图十种普通敌人各 %d 场（同 LIVE-MARCUS-01 基线）：两面 / 三面圆盾，协防对守纪；没有哪种敌人场场零损伤" % L.FIGHTS)
	var c := _c()
	for n in [2, 3]:
		var base := _score(c, n, {})
		var disc := _score(c, n, {"discipline": 1})
		print("MARCUS-02 balance %d shields [wins, zero-damage wins] guard      %s" % [n, base])
		print("MARCUS-02 balance %d shields [wins, zero-damage wins] discipline %s" % [n, disc])
		t.check(L._sum(disc, 0) >= L._sum(base, 0), "%d 面：守纪胜场 %d ≥ 协防 %d" % [n, L._sum(disc, 0), L._sum(base, 0)])
		for id in L.FOES:
			t.check(int(disc[id][1]) < L.FIGHTS, "%d 面守纪 · %s：零损伤 %d / %d" % [n, id, disc[id][1], L.FIGHTS])


## 三张牌各自单拿的对照：[名字, 军功, 不拿时, 拿了以后]。盾墙要先有守纪，所以和「只有守纪」比
const SOLO: Array = [
	["line", 0, {}, {"line": 1}],
	["array", 0, {}, {"array": 1}],
	["array_top", LAUREL, {}, {"array": 1}],
	["array_top3", LAUREL, {}, {"array": 3}],
	["wall", 0, {"discipline": 1}, {"discipline": 1, "wall": 1}],
]
const LAUREL := 999


static func run_balance_solo(t: TestCase) -> void:
	t.begin("MARCUS-02 · 列阵、盾墙、守住阵线各自单拿，对十种敌人各 %d 场：总胜场不低于不拿，没有哪种敌人场场零损伤" % L.FIGHTS)
	var c := _c()
	var m: ItemInstance = _board(c, Vector2i(0, 1), LAUREL)[1]
	t.eq(MarcusShieldArray.array_block(P07MarcusHonorPreview.stage_for(m.def.growth, GrowthProfile.honor_of(m)), 1), 2.5, "军功够到桂冠")
	for n in [2, 3]:
		for row: Array in SOLO:
			var without := _score(c, n, row[2], row[1])
			var with_card := _score(c, n, row[3], row[1])
			print("MARCUS-02 solo %d shields %s without %s" % [n, row[0], without])
			print("MARCUS-02 solo %d shields %s with    %s" % [n, row[0], with_card])
			t.check(L._sum(with_card, 0) >= L._sum(without, 0), "%d 面 · %s：胜场 %d ≥ %d" % [n, row[0], L._sum(with_card, 0), L._sum(without, 0)])
			for id in L.FOES:
				t.check(int(with_card[id][1]) < L.FIGHTS, "%d 面 · %s · %s：零损伤 %d / %d" % [n, row[0], id, with_card[id][1], L.FIGHTS])
