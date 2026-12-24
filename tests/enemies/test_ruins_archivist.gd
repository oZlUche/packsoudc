## RUINS-BOSS-03：编目的人（设计稿 docs/plans/2026-12-24-third-bosses.md「编目的人」）——
## 按件数从多到少登记，敌情标的就是打的；五类各减各的；空白铭牌和它正上方那件不算；第三次以后合上册子加伤害；
## 三位首领机会一样，没掷中他的种子和原来一样；编目册
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const Preview := preload("res://ui/game/core_intel_preview.gd")
const BOSS := &"archivist"
const SEC := StatMath.ONE
const TIER := 3
## 两件武器、两件盾甲、三件饰物、一件宠物、一件杂物
const MIXED := [["longsword", Vector2i(0, 0)], ["knife", Vector2i(2, 0)], ["round_shield", Vector2i(4, 0)], ["leather_armor", Vector2i(4, 3)],
	["warding_charm", Vector2i(0, 5)], ["warding_charm", Vector2i(1, 5)], ["warding_charm", Vector2i(2, 5)], ["rope_coil", Vector2i(7, 6)]]


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _me(board: GridInventory, hp := 9000.0) -> CombatantSpec:
	var compile := func(away: int) -> CombatantSpec:
		var base := CombatantBaseline.new()
		base.base_stats = {"max_hp": hp, "max_stamina": 160.0, "regen_stamina": 12.0}
		var input := CompileInput.of(base)
		input.adjacency_without = away
		return BattleCompiler.compile(board, input)
	var spec := compile.call(0) as CombatantSpec
	spec.catalog_plan = BagCatalog.plan(board, compile)
	return spec


## 停在手里的一场：他不还手
static func _still(c: TestSupport.Content, board: GridInventory) -> BattleContext:
	var foe := Trio._player(c, [], 90000.0)
	foe.trick = BagCatalog.ID
	BagCatalog.mark(foe, board)
	var ctx := BattleContext.new()
	ctx.sides = [CombatantRuntime.from_spec(_me(board), 0), CombatantRuntime.from_spec(foe, 1)] as Array[CombatantRuntime]
	for s in ctx.sides:
		s.bind_context(ctx)
	return ctx


static func _walk(ctx: BattleContext, at: float) -> void:
	while FoeTrick.next_due(ctx) >= 0 and FoeTrick.next_due(ctx) <= StatMath.from_float(at):
		ctx.now = FoeTrick.next_due(ctx)
		FoeTrick.resolve_due(ctx)
	ctx.now = StatMath.from_float(at)


static func _hit(ctx: BattleContext, from: int, uid: int, amount := 100) -> int:
	var victim := ctx.sides[1 - from].resources
	var before := victim.current(BattleStats.RES_HP)
	DamageResolver.deal(ctx, ctx.sides[1 - from], amount * SEC, DamageTypes.PHYSICAL, from, uid, DamagePacket.Route.ATTACK)
	return StatMath.to_int(before - victim.current(BattleStats.RES_HP))


static func _kinds(board: GridInventory) -> Array:
	return BagCatalog.order(board).map(func(row: Array) -> String: return String(row[0]))


static func run_order(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 件数多的先登记，一样多照固定先后，最多三类；包、换下来的不算；标的和写进敌人的是同一份")
	var c := _c()
	var board := Bosses._board(t, c, MIXED)
	t.eq(_kinds(board), ["trinket", "weapon", "guard"], "三件饰物，两件武器，两件盾甲")
	var foe := Trio._player(c, [], 100.0)
	BagCatalog.mark(foe, board)
	t.eq(BagCatalog.listed_kinds(foe.trick_value), [&"trinket", &"weapon", &"guard"], "编码")
	t.eq(foe.trick_rows, [1, 1, 1, 2, 2, 3, 3], "每件第几个")
	for item in board.items():
		if item.def.id == &"warding_charm":
			item.set_benched(true)
	t.eq(_kinds(board), ["weapon", "guard", "other"], "换下来的饰物不算")
	t.eq(BagCatalog.kind_of(c.items.get_def(&"pet_rope_ratling")), &"pet", "宠物")
	board = Bosses._board(t, c, [["knife", Vector2i(0, 0)]])
	t.eq(_kinds(board), ["weapon"], "只有一类")
	t.eq(_kinds(GridInventory.new(Vector2i(3, 3), 0, false)), [], "空包")


static func run_blank(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 空白铭牌自己、和它正上方挨着的那件哪一类都不算；挨着它别的边的照算")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(2, 0)], ["knife", Vector2i(4, 0)]])
	var under := board.get_item(board.items()[0].uid)
	var low := 0
	for cell in under.cells():
		low = maxi(low, cell.y)
	t.check(board.place(ItemInstance.create(c.items.get_def(&"blank_tag")), Vector2i(2, low + 1)), "铭牌贴在底下")
	t.eq(BagCatalog.kinds_of(board), {&"weapon": [board.items()[1].uid]}, "只剩另一把")
	board = Bosses._board(t, c, [["knife", Vector2i(2, 0)], ["blank_tag", Vector2i(3, 0)]])
	t.eq((BagCatalog.kinds_of(board).get(&"weapon", []) as Array).size(), 1, "贴在旁边不算")
	board = Bosses._board(t, c, [["knife", Vector2i(2, 0)]])
	t.check(board.place(ItemInstance.create(c.items.get_def(&"blank_tag")), Vector2i(3, 0), 3), "铭牌转朝左")
	t.check(not BagCatalog.kinds_of(board).has(&"weapon"), "指着左边那把：不算")


static func run_each(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 五类各减三成：伤害、格挡、庇护、治疗、回复、给别的东西的加成；没轮到的不减；真实伤害不减")
	var c := _c()
	# 饰物：庇护 3 → 2.1；武器：100 → 70；盾：格挡少三成
	var ctx := _still(c, Bosses._board(t, c, MIXED))
	var me := ctx.sides[0]
	var sword := 0
	for uid: int in me.item_defs:
		if me.item_defs[uid] == &"longsword":
			sword = uid
	var block := me.stat(BattleStats.BLOCK)
	t.eq(me.aegis_value(), 3 * SEC, "开战庇护 3")
	_walk(ctx, 4.9)
	t.eq([me.aegis_value(), _hit(ctx, 0, sword)], [3 * SEC, 100], "5 秒前都是整的")
	_walk(ctx, 5.0)
	t.eq([me.aegis_value(), _hit(ctx, 0, sword)], [StatMath.from_float(2.1), 100], "先是饰物")
	_walk(ctx, 10.0)
	t.eq([_hit(ctx, 0, sword), me.stat(BattleStats.BLOCK)], [70, block], "再是武器")
	var foe_hp := ctx.sides[1].resources.current(BattleStats.RES_HP)
	var true_hit := DamagePacket.create(DamageTypes.PHYSICAL, 50 * SEC, ctx.sides[1], 0, sword, DamagePacket.Route.ATTACK)
	true_hit.pure = true
	DamageResolver.resolve(ctx, true_hit)
	t.eq(foe_hp - ctx.sides[1].resources.current(BattleStats.RES_HP), 50 * SEC, "真实伤害照旧")
	_walk(ctx, 15.0)
	t.check(block > 0 and absi(me.stat(BattleStats.BLOCK) - StatMath.mul(block, StatMath.from_percent(70))) <= 1, "最后是盾 %d → %d" % [block, me.stat(BattleStats.BLOCK)])
	_walk(ctx, 60.0)
	t.eq(_hit(ctx, 0, sword), 70, "只减一次，直到打完")
	# 宠物
	ctx = _still(c, Bosses._board(t, c, [["pet_ember_pup", Vector2i(0, 0)]]))
	var pet: int = ctx.sides[0].item_defs.keys()[0]
	_walk(ctx, 5.0)
	t.eq(_hit(ctx, 0, pet), 70, "宠物")
	# 其余：药给的治疗
	ctx = _still(c, Bosses._board(t, c, [["salve", Vector2i(0, 0)]]))
	me = ctx.sides[0]
	var heals: Array[int] = []
	for when in [1.0, 6.0]:
		_walk(ctx, when)
		me.resources.change(BattleStats.RES_HP, -5000 * SEC, BattleEvent.REASON_COST)
		var was := me.resources.current(BattleStats.RES_HP)
		for rt: RuleRuntime in me.rules:
			for e in rt.rule.effects:
				if e is ChangeResource:
					(e as ChangeResource).apply(RuleContext.create(ctx, me, rt))
		heals.append(me.resources.current(BattleStats.RES_HP) - was)
	t.check(heals[0] > 0 and absi(heals[1] - StatMath.mul(heals[0], StatMath.from_percent(70))) <= 1, "其余：药 %s" % str(heals))


static func run_bonus(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 饰物给别的东西的加成也少三成：挨着的磨刀石、全部武器的算筹；自己的每秒回复也是")
	var c := _c()
	for row: Array in [["whetstone", Vector2i(1, 0)], ["counting_rods", Vector2i(4, 4)]]:
		var bare := _still(c, Bosses._board(t, c, [["longsword", Vector2i(0, 0)]]))
		var ctx := _still(c, Bosses._board(t, c, [["longsword", Vector2i(0, 0)], row]))
		var sword: int = ctx.sides[0].item_defs.find_key(&"longsword")
		var plain := bare.sides[0].item_stat(bare.sides[0].item_defs.find_key(&"longsword"), BattleStats.DAMAGE)
		var with := ctx.sides[0].item_stat(sword, BattleStats.DAMAGE)
		_walk(ctx, 10.0)     # 武器、饰物都登记了；武器自己那三成在打出去时减，这里只看加成
		var after := ctx.sides[0].item_stat(sword, BattleStats.DAMAGE)
		t.check(with > plain and absi(after - plain - StatMath.mul(with - plain, StatMath.from_percent(70))) <= 40, "%s：%d → %d → %d" % [row[0], plain, with, after])
	var clasp := _still(c, Bosses._board(t, c, [["blank_clasp", Vector2i(3, 3)]]))
	var regen := clasp.sides[0].stat(BattleStats.REGEN_STAMINA)
	_walk(clasp, 5.0)
	t.check(absi(regen - clasp.sides[0].stat(BattleStats.REGEN_STAMINA) - StatMath.from_float(1.2)) <= 4, "留白扣四格 +4 → +2.8")


static func run_shut(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 第 15 秒登记完第三类，合上册子，他的伤害 +40%；不够三类也是那时合上")
	var c := _c()
	for kit: Array in [MIXED.filter(func(row: Array) -> bool: return row[0] != "leather_armor"), [["knife", Vector2i(0, 0)]]]:
		var ctx := _still(c, Bosses._board(t, c, kit))
		ctx.sides[0].block_layers.clear()
		ctx.sides[0].aegis_layers.clear()
		ctx.sides[0].mark_dirty()
		_walk(ctx, 14.9)
		t.eq(_hit(ctx, 1, 0), 100, "之前")
		_walk(ctx, 15.0)
		t.eq(_hit(ctx, 1, 0), 140, "之后")
		t.eq(FoeTrick.next_due(ctx), -1, "不再登记")


static func run_fight(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 真打一场：登记三次、合上一次；战记写得出；存下来重打一致")
	var c := _c()
	var board := Bosses._board(t, c, MIXED + [["whetstone", Vector2i(1, 0)]])
	var me := _me(board, 5000.0)
	var foe := Bosses._foe(c, BOSS, TIER, 0)
	foe.max_hp = 9000 * SEC
	BagCatalog.mark(foe, board)
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("book"), 30.0, null)
	var r := BattleSim.run(me, foe, Trio._rng("book"), 30.0)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	var seen := []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == BagCatalog.ID:
			seen.append([StatMath.to_int(e.time), e.payload.get("kind", "shut")])
	t.eq(seen, [[5, "trinket"], [10, "weapon"], [15, "guard"], [15, "shut"]], "先后和时刻")
	var text := "\n".join(BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "编目的人"], [{}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l)))
	t.check(text.contains("饰物登记在册，效果 −30%") and text.contains("册子合上了，伤害 +40%"), "战记")


static func run_book(t: TestCase) -> void:
	t.begin("RUINS-BOSS-03 · 编目册：背包里每有一类，全部武器伤害 +5%；他一半掉")
	var c := _c()
	for row: Array in [[[["longsword", Vector2i(0, 0)]], 10], [MIXED, 20]]:     # 册子自己是饰物
		var plain := _me(Bosses._board(t, c, row[0]))
		var with := _me(Bosses._board(t, c, row[0] + [["index_book", Vector2i(7, 2)]]))
		for i in plain.items.size():
			if plain.items[i].def_id == &"longsword":
				var base := plain.items[i].stats.total_of(BattleStats.DAMAGE)
				t.eq(with.items[i].stats.total_of(BattleStats.DAMAGE) - base, StatMath.mul(base, StatMath.from_percent(row[1])), "+%d%%" % row[1])
	var drops := 0
	for i in 40:
		drops += int((Trio._build(c, BOSS, TIER, i)["content"].get("spoils", []) as Array).has("index_book"))
	t.check(drops >= 10 and drops <= 30, "%d / 40" % drops)


static func frame_run(t: TestCase, root: Window) -> void:
	t.begin("RUINS-BOSS-03 · 正式开局：三位首领机会一样；没掷中他的种子和原来一样；迹象、敌情、开战是同一份；第一次打通以前没有他")
	var game: Node = Setup._game(root, "archivist")
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.core_clears.append(&"free_mode")
	var rs := f.begin(f.chapter_of(&"free_mode"), null, 3, [] as Array[int], null, [], preload("res://tests/map/test_map03_thunder_ridge.gd")._normal(f), &"small")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	var core := Q._core(rs)
	var initial := core.content.duplicate(true)
	var seen := {}
	var kept := 0
	var held := rs.run_seed
	for s in 120:
		rs.run_seed = 5000 + s
		core.content = initial.duplicate(true)
		var got := RuinsCore.build(rs, core, rs.difficulty, {})
		seen[got.get("enemy", "")] = int(seen.get(got.get("enemy", ""), 0)) + 1
		if s < 40 and got.get("enemy", "") != "archivist":
			kept += 1
			t.check(str(got) == str(RuinsCore.build_pair(rs, core, rs.difficulty, {})), "种子 %d 照旧" % rs.run_seed)
	rs.run_seed = held
	t.check(int(seen.get("archivist", 0)) >= 26 and int(seen.get("archivist", 0)) <= 54 and seen.size() == 3 and kept > 15, "机会 %s" % str(seen))
	while core.content.get("enemy", "") != "archivist":
		rs.core_reward = {}
		rs.run_seed += 1
		core.content = initial.duplicate(true)
		RuinsCore.apply(rs, rs.difficulty, {})
	t.eq([rs.core_reward, rs.sign_enemy], [{}, "archivist" if rs.difficulty.intel_range <= 0 else ""], "没有另一套核心奖励；迹象写他")
	if rs.sign_enemy != "":
		t.check(Signs.message(rs, core, 1).contains("有一格空着"), Signs.message(rs, core, 1))
		t.check(Signs.message(rs, core, 2).contains("编目的人"), Signs.message(rs, core, 2))
	rs.player_baseline = CombatantBaseline.with_hp(100000)
	for id: StringName in [&"war_pack", &"longsword", &"knife", &"warding_charm"]:
		S.activate(rs, id)
	rs.travel.start_at(core.id)
	rs.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var spec := rs.events.pending_battle_spec()
	var listed := BagCatalog.order(rs.battle_board())
	t.check(FoeTrick.intel(spec).contains("先后：" + "、".join(listed.map(func(row: Array) -> String: return BagCatalog.kind_name(row[0])))), FoeTrick.intel(spec))
	f._go(GameFlow.Screen.PREBATTLE, f._prebattle_payload())
	var fought: Array = []
	rs.events.battle_finished.connect(func(_n: MapNode, done: BattleResult, _w: bool) -> void: fought.append(done))
	rs.events.start_pending_battle()
	var rows := []
	for e: BattleEvent in fought[0].log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.payload.has("listed"):
			rows.append([StringName(e.payload["kind"]), e.payload["listed"]])
	t.eq(str(rows), str(listed.slice(0, rows.size())), "标的就是打的")
	t.check(not rows.is_empty(), "登记过")
	game.free()
	S.cleanup("archivist")
