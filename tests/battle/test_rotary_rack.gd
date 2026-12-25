## 轮转架（[RotaryRack]）：架上的武器从左到右轮流出手，耐力不够就等，接着别的武器出手更疼
extends RefCounted

const RACK := &"rotary_rack"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(g: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot := 0) -> int:
	var inst := ItemInstance.create(db.get_def(id), rot)
	return inst.uid if g.place(inst, at, rot) else 0


static func _grid(db: ItemDatabase, bag := RACK) -> GridInventory:
	var g := GridInventory.new(Vector2i(12, 8), 1, true)
	_put(g, db, bag, Vector2i.ZERO)
	return g


static func _spec(g: GridInventory, stamina := 10000.0, regen := 0.0) -> CombatantSpec:
	var inp := CompileInput.new()
	inp.baseline = CombatantBaseline.new()
	inp.baseline.base_stats = {"max_hp": 100000.0, "max_stamina": stamina, "regen_stamina": regen}
	return BattleCompiler.compile(g, inp)


static func _ctx(spec: CombatantSpec) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(_spec(GridInventory.new(Vector2i.ONE, 0, false)), 1), rng)


static func _fight(spec: CombatantSpec, sec: float) -> BattleContext:
	var ctx := _ctx(spec)
	BattleSim.run_context(ctx, sec)
	return ctx


## 出手的先后：[[秒, uid]…]
static func _shots(ctx: BattleContext) -> Array:
	var out := []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			out.append([StatMath.to_float(e.time), e.get_int(&"uid")])
	return out


static func _who(shots: Array) -> Array:
	return shots.map(func(s: Array) -> int: return s[1])


## 这件不暴击的每一下（定点）
static func _hits(ctx: BattleContext, uid: int) -> Array:
	return ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid and not bool(e.payload.get("crit", false))) \
		.map(func(e: BattleEvent) -> int: return -e.get_int(&"amount"))


static func run_turns(t: TestCase) -> void:
	t.begin("轮转架 · 从左到右轮流，每件等自己的间隔 ÷ 件数；架外的照旧各打各的")
	var db := _db()
	var g := _grid(db)
	var right := _put(g, db, &"ratchet_hammer", Vector2i(3, 0))     # 1.8 秒，先放的在右边
	var left := _put(g, db, &"knife", Vector2i(1, 0))     # 0.6 秒
	var spec := _spec(g)
	t.eq(spec.racks, [[left, right] as Array[int]] as Array[Array], "按最左一格排，不看先放后放")
	t.eq(PackRules.turns(g), {left: 1, right: 2} as Dictionary[int, int], "棋盘上写 1、2")
	var shots := _shots(_fight(spec, 5.0))
	t.eq(_who(shots.slice(0, 4)), [left, right, left, right], "轮流")
	for i in 4:
		t.check(absf(shots[i][0] - [0.3, 1.2, 1.5, 2.4][i]) < 0.002, "第 %d 下在 %.2f 秒（%.3f）" % [i + 1, [0.3, 1.2, 1.5, 2.4][i], shots[i][0]])
	_put(g, db, &"bag_leather", Vector2i(6, 0))
	var free := _put(g, db, &"knife", Vector2i(6, 0))
	var mixed := _shots(_fight(_spec(g), 5.0))
	t.eq(mixed.filter(func(s: Array) -> bool: return s[1] != free), shots, "多一件架外的，架上不变")
	t.check(absf(mixed.filter(func(s: Array) -> bool: return s[1] == free)[0][0] - 0.6) < 0.002, "架外的照自己的间隔")


static func run_order(t: TestCase) -> void:
	t.begin("轮转架 · 一样左看谁靠上；架子转了也照棋盘看；存读、诊断包来回不变")
	var db := _db()
	var g := GridInventory.new(Vector2i(12, 8), 1, true)
	_put(g, db, RACK, Vector2i.ZERO, 1)
	var low := _put(g, db, &"knife", Vector2i(1, 3))
	var high := _put(g, db, &"knife", Vector2i(1, 0))
	var far := _put(g, db, &"knife", Vector2i(3, 0))
	var want := [[high, low, far] as Array[int]] as Array[Array]
	var spec := _spec(g)
	t.eq(spec.racks, want, "先上后下，再往右")
	t.eq(_spec(GridInventory.from_dict(g.to_dict(), db)).racks, want, "存读")
	var rules: Array[AbilityRule] = []
	var packed: Dictionary = JSON.parse_string(JSON.stringify(BattleInputCodec.encode(spec, rules, {})))
	var back := BattleInputCodec.decode(packed, rules)
	t.eq(_shots(_fight(back, 5.0)), _shots(_fight(spec, 5.0)), "诊断包来回，打出来一样")
	var plain := _grid(db, &"bag_leather")
	_put(plain, db, &"knife", Vector2i.ZERO)
	t.check(not BattleInputCodec.encode(_spec(plain), [] as Array[AbilityRule], {}).has("racks"), "没带时诊断包不多一个字")


static func run_follow(t: TestCase) -> void:
	t.begin("轮转架 · 接着别的武器的那一下 +15%，头一下没有；只放一件时间隔、伤害都照原样")
	var db := _db()
	var g := _grid(db)
	_put(g, db, &"bag_leather", Vector2i(5, 0))
	var a := _put(g, db, &"warhammer", Vector2i(1, 0), 3)
	t.check(a != 0, "战锤横着放，柄尾伸进旁边的包")
	var alone := _fight(_spec(g), 9.0)
	var b := 0
	for y in 5:
		for x in 4:
			if b == 0:
				b = _put(g, db, &"knife", Vector2i(x, y), 1)
	t.check(b != 0, "旁边还放得下匕首")
	var one := _hits(alone, a)
	t.eq(one.min(), one.max(), "一件：每一下一样疼")
	t.check(absf(_shots(alone)[0][0] - 2.5) < 0.002, "一件：照自己的间隔")
	var hits := _hits(_fight(_spec(g), 9.0), a)
	var first_is_hammer: bool = _spec(g).racks[0][0] == a
	t.check(absf(float(hits.max()) / float(one.max()) - 1.15) < 0.03, "接上的那一下 %.3f 倍" % (float(hits.max()) / float(one.max())))
	t.eq(hits[0] == one[0], first_is_hammer, "头一下没有加成")


static func run_stamina(t: TestCase) -> void:
	t.begin("轮转架 · 耐力不够原地等到够，轻的抢不走重的；怎么等都不够的让过去")
	var db := _db()
	var g := _grid(db)
	var knife := _put(g, db, &"knife", Vector2i(1, 0))
	var hammer := _put(g, db, &"ratchet_hammer", Vector2i(3, 0))
	var ctx := _fight(_spec(g, 12.0, 2.0), 30.0)     # 匕首 4、锤 8：一圈 12，回满要 6 秒
	var shots := _shots(ctx)
	t.check(shots.size() >= 9, "三十秒 %d 下" % shots.size())
	t.eq(_who(shots), range(shots.size()).map(func(i: int) -> int: return knife if i % 2 == 0 else hammer), "一直轮流，没有一件被跳过")
	t.check(absf(shots[4][0] - shots[2][0] - 6.0) < 0.05, "一圈正好是回满要的时间（%.3f）" % (shots[4][0] - shots[2][0]))
	t.eq(ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_SKIPPED).size(), 0, "等着不算错过")
	var poor := _who(_shots(_fight(_spec(g, 6.0, 4.0), 10.0)))
	t.check(poor.size() >= 5 and not poor.has(hammer), "上限不够锤子用：匕首不陪它干等")


static func run_gone(t: TestCase) -> void:
	t.begin("轮转架 · 正轮到的那件掉了：换下一件，不卡住；被停住的等到放开")
	var db := _db()
	var g := _grid(db)
	var a := _put(g, db, &"knife", Vector2i(1, 0))
	var b := _put(g, db, &"knife", Vector2i(2, 1), 1)
	var c := _put(g, db, &"knife", Vector2i(3, 2))
	var ctx := _ctx(_spec(g))
	ctx.sides[0].fallen[a] = true
	ctx.schedule.delay_item(0, a, 100000 * StatMath.ONE, true)
	RotaryRack.gone(ctx, ctx.sides[0], a)
	BattleSim.run_context(ctx, 5.0)
	var shots := _shots(ctx)
	t.eq(_who(shots.slice(0, 4)), [b, c, b, c], "剩下两件接着轮")
	t.check(absf(shots[1][0] - shots[0][0] - 0.3) < 0.002, "按还在的两件算")
	var held := _ctx(_spec(g))
	ItemHold.stop(held, held.sides[0], b, 2 * StatMath.ONE)
	BattleSim.run_context(held, 5.0)
	var late := _shots(held)
	t.eq(_who(late.slice(0, 3)), [a, b, c], "停住的不跳过")
	t.check(absf(late[1][0] - 2.0) < 0.002, "放开那一刻出手（%.3f）" % late[1][0])


static func run_late(t: TestCase) -> void:
	t.begin("轮转架 · 第一次出手要晚的（折着的长武器）：轮到它那一次整整晚那么多，之后照常")
	var db := _db()
	var g := _grid(db)
	_put(g, db, &"knife", Vector2i(1, 0))
	_put(g, db, &"knife", Vector2i(3, 0))
	var plain := _shots(_fight(_spec(g), 4.0))
	var spec := _spec(g)
	spec.item_of(spec.racks[0][1]).late = StatMath.ONE
	var late := _shots(_fight(spec, 5.0))
	for i in 5:
		t.check(absf(late[i][0] - plain[i][0] - (0.0 if i == 0 else 1.0)) < 0.002, "第 %d 下 %.2f → %.2f 秒" % [i + 1, plain[i][0], late[i][0]])


static func run_estimate(t: TestCase) -> void:
	t.begin("轮转架 · 每秒伤害、每秒耗耐力的估算和真打对得上")
	var db := _db()
	var g := _grid(db)
	var knife := _put(g, db, &"knife", Vector2i(1, 0))
	var hammer := _put(g, db, &"ratchet_hammer", Vector2i(3, 0))
	var spec := _spec(g)
	var shots := _who(_shots(_fight(spec, 24.0)))
	t.eq([shots.count(knife), shots.count(hammer)], [20, 20], "一圈 1.2 秒")
	t.check(absf(spec.rack_pace(knife) - 0.5) < 0.01 and absf(spec.rack_pace(hammer) - 1.5) < 0.01, "匕首慢一半，锤快一半")
	t.check(absf(float(StaminaEstimate.of(spec)["cost"]) - 10.0) < 0.05, "一圈耗 12：每秒 10（%.2f）" % float(StaminaEstimate.of(spec)["cost"]))


static func run_reach(t: TestCase) -> void:
	t.begin("轮转架 · 井字形：空着的格子放不了；大半在架上、一头伸进旁边的包也算上架，不跳过")
	var db := _db()
	var g := _grid(db)
	t.eq(_put(g, db, &"knife", Vector2i(0, 0)), 0, "角上是空的")
	var hammer := _put(g, db, &"warhammer", Vector2i(1, 0), 3)
	t.eq(hammer, 0, "旁边没有包，柄尾悬空：放不下")
	_put(g, db, &"bag_leather", Vector2i(5, 0))
	hammer = _put(g, db, &"warhammer", Vector2i(1, 0), 3)
	var knife := _put(g, db, &"knife", Vector2i(2, 3), 1)
	var spec := _spec(g, 110.0, 8.0)
	t.eq(spec.racks, [[hammer, knife] as Array[int]] as Array[Array], "战锤排第一")
	t.eq(PackRules.turns(g), {hammer: 1, knife: 2} as Dictionary[int, int], "棋盘上写 1、2")
	var who := _who(_shots(_fight(spec, 20.0)))
	t.eq(who, range(who.size()).map(func(i: int) -> int: return hammer if i % 2 == 0 else knife), "一锤一刀，没有连着两刀")


static func run_twins(t: TestCase) -> void:
	t.begin("轮转架 · 两件同名的，名字前写第几个；名字不重的照旧")
	var db := _db()
	var g := _grid(db)
	var axe := _put(g, db, &"battle_axe", Vector2i(1, 0))
	var a := _put(g, db, &"knife", Vector2i(3, 0))
	var b := _put(g, db, &"knife", Vector2i(3, 2))
	var names := CombatantSpec.item_names(_spec(g), db)
	t.eq([names[axe], names[a], names[b]], ["战斧", "2号匕首", "3号匕首"], "和棋盘角上的数字一样")
