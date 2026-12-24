## BAG-PACK-03：护送夹袋（里面不参战、那件不算超重耗时、到托付点一键放进去）；穿梭匣（右边武器带着左件出手）
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Call := preload("res://tests/battle/test_p04_call.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "bag_pack_03"
const POUCH := &"escort_pouch"
const CASE := &"shuttle_case"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot := 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	return inst if board.place(inst, at, rot) else null


static func _grid() -> GridInventory:
	return GridInventory.new(Vector2i(8, 6), 1, true)


## 打 [param sec] 秒，[param stamina] = 耐力上限（不回复）
static func _fight(board: GridInventory, sec: float, stamina := 10000.0) -> BattleContext:
	var specs: Array[CombatantSpec] = []
	for b: GridInventory in [board, GridInventory.new(Vector2i(1, 1), 0, false)]:
		var inp := CompileInput.new()
		inp.baseline = CombatantBaseline.new()
		inp.baseline.base_stats = {"max_hp": 10000.0, "max_stamina": stamina, "regen_stamina": 0.0}
		specs.append(BattleCompiler.compile(b, inp))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(specs[0], 0), CombatantRuntime.from_spec(specs[1], 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	Call._run(ctx, sec)
	return ctx


static func _times(ctx: BattleContext, uid: int) -> Array[float]:
	var out: Array[float] = []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			out.append(StatMath.to_float(e.time))
	return out


## 这一件不暴击时一下打多少
static func _least_hit(ctx: BattleContext, uid: int) -> float:
	var out := INF
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == uid:
			out = minf(out, -float(e.get_int(&"amount")))
	return out


static func run_catalog(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 两只包：稀有、2×2 / 3×2、说明留空、进标准包池；悬浮窗写着规则")
	var db := _db()
	var pool := load("res://data/bag_pools/standard.tres") as BagPool
	for row in [[POUCH, Vector2i(2, 2)], [CASE, Vector2i(3, 2)]]:
		var d := db.get_def(row[0])
		t.check(d != null and d.is_bag and d.rarity == 2 and d.description == "" and d.shape.size_rotated(0) == row[1], "%s 数据" % row[0])
		t.check(pool.entries.any(func(e: BagPoolEntry) -> bool: return e.bag == row[0]), "%s 进标准包池" % row[0])
	t.eq(ItemTooltip.haul_lines(ItemInstance.create(db.get_def(POUCH)), null).size(), 2, "夹袋两句")
	t.eq(PackRules.tip_lines(ItemInstance.create(db.get_def(CASE)), null).size(), 2, "穿梭匣两句")


static func run_pouch_battle(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 夹袋里的整件不参战、不给相邻；压着边的照常参战；没带时战斗不变")
	var db := _db()
	var g := _grid()
	_put(g, db, POUCH, Vector2i(0, 0))
	_put(g, db, &"bag_small", Vector2i(2, 0))
	var held := _put(g, db, &"knife", Vector2i(0, 0))
	var out := _put(g, db, &"knife", Vector2i(2, 0))
	t.check(HaulRelief.held(g, held) and not HaulRelief.held(g, out), "只有夹袋里那把被护着")
	var ctx := _fight(g, 5.0)
	t.eq([_times(ctx, held.uid).size(), _times(ctx, out.uid).size() > 0], [0, true], "夹袋里一下不出，外面照常")
	var spec := BattleCompiler.compile(g, CompileInput.new())
	t.check(spec.item_of(held.uid) == null, "编译里没有它：没有加成也没有相邻")
	t.check(ItemTooltip.haul_lines(held, g).size() == 1, "悬浮窗写着不参战")
	g.remove(held.uid)
	var across := ItemInstance.create(db.get_def(&"scimitar"))
	g.remove(out.uid)
	t.check(g.place(across, Vector2i(1, 0), 1), "横跨的摆法")
	t.check(not HaulRelief.held(g, across), "横跨两只包的不算在夹袋里")
	t.check(BattleCompiler.compile(g, CompileInput.new()).item_of(across.uid) != null, "照常参战")


static func run_pouch_escort(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 护着的条件：正好一件非消耗品；药、箭、两件都不算")
	var db := _db()
	var g := _grid()
	_put(g, db, POUCH, Vector2i(0, 0))
	t.eq(HaulRelief.escort_weight(g), 0, "空的")
	var ore := _put(g, db, &"iron_ore", Vector2i(0, 0))
	t.eq(HaulRelief.escorted(g), [ore] as Array[ItemInstance], "一件矿石")
	t.eq(HaulRelief.escort_weight(g), ItemWeight.of_in(ore, g), "全重都不算")
	_put(g, db, &"copper_ore", Vector2i(1, 1))
	t.eq(HaulRelief.escorted(g).size(), 0, "两件就不算")
	g.remove(g.cell_uid(Vector2i(1, 1)))
	g.remove(ore.uid)
	_put(g, db, &"bandage", Vector2i(0, 0))
	t.eq(HaulRelief.escorted(g).size(), 0, "药不算")


static func run_pouch_road(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 走路：护着的那件不算超重耗时，负重读数和级数照旧；和折返包各算各的，不重复减")
	var c := CS._content()
	var who: CharacterDef = null
	for x in c.characters:
		if x.weight_capacity > 0:
			who = x
			break
	var s := CS._start(c, who)
	if s == null:
		t.check(false, "开局")
		return
	if s.encumbrance == null:
		s.encumbrance = EncumbranceRules.standard()
	s.character = s.character.duplicate()
	s.character.weight_capacity = 6
	var db := s.items
	s.board.clear()
	_put(s.board, db, POUCH, Vector2i(0, 0))
	_put(s.board, db, &"return_pack", Vector2i(2, 0))
	var ore := _put(s.board, db, &"iron_ore", Vector2i(0, 0))
	_put(s.board, db, &"iron_ore", Vector2i(2, 0))
	_put(s.board, db, &"iron_ore", Vector2i(3, 0))
	var cap := s.carry_capacity()
	var full := s.carry_weight()
	var each := ItemWeight.of_in(ore, s.board)
	t.eq(full, each * 3, "读数按全重")
	t.eq(s.encumbrance_level(), s.encumbrance.level_of(full, cap), "级数按全重")
	var mult := func(w: int) -> int: return s.encumbrance.travel_mult_of(s.encumbrance.level_of(w, cap))
	t.eq(s.travel.action_cost_mult, mult.call(each * 2), "走路按少一件算")
	t.check(int(mult.call(each * 2)) != int(mult.call(full)) or int(mult.call(each)) != int(mult.call(full)), "这个上限看得出差别")
	var here := s.travel.current_id
	var to: int = s.travel.available_moves()[0]
	s.travel.step_to(to)
	s.map.layout_meta[HaulRelief.BACKS_KEY] = 2     # 不花行动点的两步用掉了（BAG-EVEN-02）
	t.eq(s.travel.cost_of(MoveIntent.step(to, here, 1)), mult.call(each), "走回头路：折返包里两件算一半，夹袋那件只减一次")
	var back := RunState.from_dict(s.to_dict(), s.chapter, s.items, s.enemies, s.sets)
	t.eq([back.road_weight(), HaulRelief.escorted(back.board).size()], [s.road_weight(), 1], "存读后一样")
	back.dispose()
	s.dispose()


static func run_case_battle(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 穿梭匣：慢武器带匕首、匕首带绷带；左件不自己出手，也不会快过自己的冷却")
	var db := _db()
	# 匕首（0.6 秒）配慢武器（1.8 秒）：每一下都带得动
	var g := _grid()
	_put(g, db, CASE, Vector2i(0, 0))
	var knife := _put(g, db, &"knife", Vector2i(0, 0))
	var hammer := _put(g, db, &"ratchet_hammer", Vector2i(1, 0))
	var ctx := _fight(g, 8.0)
	t.check(_times(ctx, hammer.uid).size() >= 4, "慢武器照常")
	t.eq(_times(ctx, knife.uid), _times(ctx, hammer.uid), "匕首正好跟着每一下")
	t.check(Call._fires(ctx).all(func(f: Dictionary) -> bool: return int(f["uid"]) != knife.uid or f["kind"] == "call"), "都是被带动的")
	var alone := _grid()
	_put(alone, db, &"bag_leather", Vector2i(0, 0))
	var free := _put(alone, db, &"knife", Vector2i(0, 0))
	t.check(absf(_least_hit(ctx, knife.uid) / _least_hit(_fight(alone, 8.0), free.uid) - 1.0 - ShuttleCase.HIT_PCT / 100.0) < 0.02, "带出来的那一下更疼（BAG-EVEN-02）")
	# 绷带（2 秒）配匕首（0.6 秒）：没好就错过
	var g2 := _grid()
	_put(g2, db, CASE, Vector2i(0, 0))
	var holder := _put(g2, db, &"bandage", Vector2i(0, 0))
	var fast := _put(g2, db, &"knife", Vector2i(1, 0))
	var ctx2 := _fight(g2, 12.0)
	var heals := _times(ctx2, holder.uid)
	var stabs := _times(ctx2, fast.uid)
	t.check(heals.size() >= 3 and heals.size() < stabs.size(), "绷带 %d 下、匕首 %d 下" % [heals.size(), stabs.size()])
	t.check(heals[0] >= 1.999, "第一下也要等满自己的冷却（%.2f）" % heals[0])
	for i in range(1, heals.size()):
		t.check(heals[i] - heals[i - 1] >= 1.999, "相隔不短于 2 秒（%.2f）" % (heals[i] - heals[i - 1]))
	t.check(heals.all(func(x: float) -> bool: return stabs.has(x)), "都落在匕首出手的那一刻")
	t.check(not Call._overflowed(ctx) and not Call._overflowed(ctx2), "没有连锁溢出")
	# 右边两把：同一刻也只带一次
	var g3 := _grid()
	_put(g3, db, CASE, Vector2i(0, 0))
	var k3 := _put(g3, db, &"knife", Vector2i(0, 0))
	_put(g3, db, &"knife", Vector2i(1, 0))
	_put(g3, db, &"knife", Vector2i(2, 0))
	var hits := _times(_fight(g3, 6.0), k3.uid)
	for i in range(1, hits.size()):
		t.check(hits[i] - hits[i - 1] >= 0.599, "两把一起带也不快过 0.6 秒")


static func run_case_estimate(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 每秒伤害的估算：左件按被带动的次数算，和真打的次数对得上；右边没有武器 = 0")
	var db := _db()
	for right: StringName in [&"ratchet_hammer", &"knife"]:
		var g := _grid()
		_put(g, db, CASE, Vector2i(0, 0))
		var left := _put(g, db, &"knife", Vector2i(0, 0))
		var driver := _put(g, db, right, Vector2i(1, 0))
		var alone := _grid()
		_put(alone, db, &"bag_leather", Vector2i(0, 0))
		var free := _put(alone, db, &"knife", Vector2i(0, 0))
		var full := BattleCompiler.compile(alone, CompileInput.new())
		var spec := BattleCompiler.compile(g, CompileInput.new())
		var share := spec.estimated_dps_of(spec.item_of(left.uid)) / full.estimated_dps_of(full.item_of(free.uid))
		var fought := float(_times(_fight(g, 36.0), left.uid).size()) / _times(_fight(alone, 36.0), free.uid).size() * (1.0 + ShuttleCase.HIT_PCT / 100.0)
		t.check(absf(share - fought) < 0.06, "右边 %s：估算是自己出手的 %.2f，真打（算上更疼的那三成）%.2f" % [right, share, fought])
		g.remove(driver.uid)
		var idle := BattleCompiler.compile(g, CompileInput.new())
		t.eq(idle.estimated_dps_of(idle.item_of(left.uid)), 0.0, "右边空着：0")


static func run_case_cost(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 左件照付自己的消耗，付不起就不出；右边没武器左件沉默；横跨的两边都不算")
	var db := _db()
	var g := _grid()
	_put(g, db, CASE, Vector2i(0, 0))
	var knife := _put(g, db, &"knife", Vector2i(0, 0))
	var hammer := _put(g, db, &"ratchet_hammer", Vector2i(1, 0))
	var ctx := _fight(g, 2.0, 12.0)
	t.eq([_times(ctx, hammer.uid).size(), _times(ctx, knife.uid).size(), Call._cur(ctx)], [1, 1, 0], "8 + 4 正好扣完")
	var poor := _fight(g, 2.0, 10.0)
	t.eq([_times(poor, hammer.uid).size(), _times(poor, knife.uid).size(), Call._cur(poor)], [1, 0, 2], "剩 2 点：匕首付不起，不扣")
	g.remove(hammer.uid)
	t.eq(_times(_fight(g, 5.0), knife.uid).size(), 0, "右边空着：左件不出手")
	t.eq(ShuttleCase.pairing(g, g.get_item(g.bag_at(Vector2i.ZERO)), ShuttleCase.self_acting), {"left": knife.uid, "right": [] as Array[int]}, "接法")
	g.remove(knife.uid)
	var flat := _put(g, db, &"knife", Vector2i(0, 0), 1)
	t.check(flat != null, "横放占左右各一格")
	t.check(_times(_fight(g, 5.0), flat.uid).size() > 3, "横跨的照常自己出手")


static func run_case_turned(t: TestCase) -> void:
	t.begin("BAG-PACK-03 · 匣子四个朝向、存读、诊断包来回：左右不错位")
	var db := _db()
	for rot in 4:
		var g := _grid()
		var bag := _put(g, db, CASE, Vector2i(1, 1), rot)
		var left_cells := bag.absolute_cells([Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i])
		var right_cells := bag.absolute_cells([Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i])
		var low := func(cs: Array[Vector2i]) -> Vector2i: return Vector2i(mini(cs[0].x, cs[1].x), mini(cs[0].y, cs[1].y))
		var knife := _put(g, db, &"knife", low.call(left_cells), rot)
		var hammer := _put(g, db, &"ratchet_hammer", low.call(right_cells), rot)
		var want := {"left": knife.uid, "right": [hammer.uid] as Array[int]}
		t.eq(ShuttleCase.pairing(g, bag, ShuttleCase.self_acting), want, "朝向 %d" % rot)
		var on := PackRules.marks(g).filter(func(m: Dictionary) -> bool: return m["on"]).map(func(m: Dictionary) -> Vector2i: return m["cell"])
		t.check(on.size() == 2 and on.all(func(c: Vector2i) -> bool: return left_cells.has(c)), "朝向 %d：标在左列" % rot)
		var again := GridInventory.from_dict(g.to_dict(), db)
		t.eq(ShuttleCase.pairing(again, again.get_item(bag.uid), ShuttleCase.self_acting), want, "朝向 %d 存读" % rot)
		var spec := BattleCompiler.compile(g, CompileInput.new())
		t.eq(spec.shuttle, {hammer.uid: knife.uid}, "编译接上")
		var rules: Array[AbilityRule] = []
		var packed: Dictionary = JSON.parse_string(JSON.stringify(BattleInputCodec.encode(spec, rules, {})))
		t.eq(BattleInputCodec.decode(packed, rules).shuttle, spec.shuttle, "诊断包来回")
	var plain := _grid()
	_put(plain, db, &"bag_small", Vector2i(0, 0))
	_put(plain, db, &"knife", Vector2i(0, 0))
	t.check(not BattleInputCodec.encode(BattleCompiler.compile(plain, CompileInput.new()), [] as Array[AbilityRule], {}).has("shuttle"), "没带时诊断包不多一个字")


static func frame_entrust(t: TestCase, root: Window) -> void:
	t.begin("BAG-PACK-03 · 免费撤离点：一键把护着的那件放进托付格；放不下就留着并说原因；没有护着的不出这颗键")
	var c = NodeScreens._content()
	Support.cleanup(PREFIX)
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(PREFIX)["run"])
	game.meta_path = String(Support.paths(PREFIX)["meta"])
	game.settings_path = String(Support.paths(PREFIX)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var run := flow.begin(c.chapter, NodeScreens._kit(c), 1)
	var free := SafeTests.extract_node(run, true) if run != null else null
	if free == null:
		t.check(false, "开局、有免费撤离点")
		game.queue_free()
		return
	flow.pick_spawn(run.map.entry_ids[0])
	run.board.clear()
	_put(run.board, c.items, POUCH, Vector2i(0, 0))
	SafeTests.stand_on(run, free)
	t.check(flow.open_safe(free), "开托付屏")
	var screen = game.overlay()
	t.check(not screen._escort_key.visible, "夹袋空着：没有这颗键")
	var ore := _put(run.board, c.items, &"iron_ore", Vector2i(0, 0))
	t.check(screen._escort_key.visible and screen._escort_key.text.contains(Names.of(ore.def)), "键上写着%s" % Names.of(ore.def))
	screen._escort_key.pressed.emit()
	var safe := SafeModule.of(run)
	t.check(safe.inventory.has_item(ore.uid) and not run.board.has_item(ore.uid), "放进托付格")
	t.check(not safe.is_sealed(ore.uid) and not screen._escort_key.visible, "还没关上，拿得回；键收起")
	while safe.inventory.try_add(ItemInstance.create(c.items.get_def(&"copper_ore"))):
		pass
	var more := _put(run.board, c.items, &"iron_ore", Vector2i(0, 0))
	screen._escort_key.pressed.emit()
	t.check(run.board.has_item(more.uid) and not safe.inventory.has_item(more.uid), "格子满了：东西还在夹袋里")
	t.check(game.escape(), "关上")
	t.check(safe.is_sealed(ore.uid), "交出去了")
	game.queue_free()
	Support.cleanup(PREFIX)
