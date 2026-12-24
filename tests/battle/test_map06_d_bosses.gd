## MAP06-D 缠根林海两名首领（设计稿 docs/plans/2026-12-23-map-06-tangled-wood.md「首领」）——
## 合抱老树：缠四周空格最多的武器，战前标的和开战缠的是同一把，挪动跟着变，没有武器、塞紧了都不缠；
## 驮蜂巢的熊：每掉一成放一群蜂，只放一次，火每秒最多赶走一群；两名首领各有两套不同的包打得赢
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const LightBoss := preload("res://tests/enemies/light_boss.gd")
const Prebattle := preload("res://ui/game/prebattle_screen.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Wood := preload("res://tests/map/test_map06_tangled_wood.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const TIER := 3
const FIGHTS := 40


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _me(board: GridInventory, hp := 9000.0) -> CombatantSpec:
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": hp, "max_stamina": 160.0, "regen_stamina": 12.0}
	var me := BattleCompiler.compile(board, CompileInput.of(base))
	me.snare_target = BranchSnare.target_of(board, me)
	return me


static func _rows(r: BattleResult, effect: StringName, phase := &"") -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == effect and (phase == &"" or e.get_name(&"phase") == phase):
			out.append(e)
	return out


static func _name(board: GridInventory, uid: int) -> StringName:
	return board.get_item(uid).def.id if uid > 0 else &""


static func run_snare_target(t: TestCase) -> void:
	t.begin("MAP06-D · 枝条缠哪把：四周空格最多的武器；一样多缠伤害高的；背包外面不算空格；塞紧了、没有武器都不缠")
	var c := _c()
	var board := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["knife", Vector2i(4, 3)]])
	var sword := _uid(board, &"longsword")
	var knife := _uid(board, &"knife")
	t.eq([BranchSnare.open_cells(board, board.get_item(sword)).size(), BranchSnare.open_cells(board, board.get_item(knife)).size()], [_edge_free(board, sword), _edge_free(board, knife)], "空格数和逐格数的一样")
	t.eq(_name(board, _me(board).snare_target), &"knife", "长剑贴着角，匕首四面都空：缠匕首")
	for at: Vector2i in [Vector2i(4, 2), Vector2i(4, 5), Vector2i(3, 3), Vector2i(3, 4), Vector2i(5, 3), Vector2i(5, 4)]:
		if board.cell_uid(at) == GridInventory.EMPTY_UID:
			board.place(ItemInstance.create(c.items.get_def(&"link_pin")), at)
	t.eq(_name(board, _me(board).snare_target), &"longsword", "匕首塞紧：换成长剑")
	board.get_item(sword).set_benched(true)
	t.eq(_me(board).snare_target, 0, "长剑不参战：剩下的匕首四周没有空格，伸不进去")
	t.eq(_me(Bosses._board(t, c, [["link_pin", Vector2i(3, 3)]])).snare_target, 0, "没有武器")
	var rooted := GridInventory.new(Vector2i(8, 7), 0, true)
	for row: Array in [["war_pack", Vector2i(0, 0)], ["steel_stiletto", Vector2i(0, 0)], ["knife", Vector2i(2, 0)]]:
		t.check(rooted.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1]), "摆 %s" % row[0])
	t.eq(_name(rooted, _me(rooted).snare_target), &"knife", "包里：匕首四周空格多")
	for at: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 0)]:
		t.check(rooted.add_root(at), "长一格根须")
	t.eq(_name(rooted, _me(rooted).snare_target), &"steel_stiletto", "根须占着的不算空格：各剩一格，换成伤害高的钢刺")
	t.eq(BranchSnare.target_of(null, null), 0, "没有棋盘不报错")
	var pair := Bosses._board(t, c, [["knife", Vector2i(1, 2)], ["quenched_dagger", Vector2i(5, 2)]])
	var spec := _me(pair)
	var best := &"knife" if _damage(spec, pair, &"knife") > _damage(spec, pair, &"quenched_dagger") else &"quenched_dagger"
	if _edge_free(pair, _uid(pair, &"knife")) == _edge_free(pair, _uid(pair, &"quenched_dagger")):
		t.eq(_name(pair, spec.snare_target), best, "空格一样多：缠伤害高的")
	else:
		t.check(false, "两把匕首四周空格应当一样多")


static func _uid(board: GridInventory, id: StringName) -> int:
	for item in board.items():
		if item.def.id == id:
			return item.uid
	return 0


static func _damage(spec: CombatantSpec, board: GridInventory, id: StringName) -> int:
	return spec.item_of(_uid(board, id)).stats.total_of(BattleStats.DAMAGE)


## 逐格扫一遍棋盘，数挨着它的空格
static func _edge_free(board: GridInventory, uid: int) -> int:
	var n := 0
	for y in board.size.y:
		for x in board.size.x:
			var p := Vector2i(x, y)
			if board.cell_uid(p) != GridInventory.EMPTY_UID:
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if board.cell_uid(p + d) == uid:
					n += 1
					break
	return n


static func run_snare_fight(t: TestCase) -> void:
	t.begin("MAP06-D · 开战缠的就是那把：6 秒起每 6 秒一次，停 2 秒不出手；没得缠就不发生；战记、战斗包重跑一致")
	var c := _c()
	var board := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["knife", Vector2i(4, 3)]])
	var me := _me(board)
	var foe := Trio._player(c, [], 90000.0)
	foe.snares = true
	var r := BattleSim.run(me, foe, Trio._rng("snare"), 20.0)
	var rows := _rows(r, BranchSnare.EFFECT)
	t.eq(rows.map(func(e: BattleEvent) -> Array: return [StatMath.to_float(e.time), e.get_int(&"target")]), [[6.0, me.snare_target], [12.0, me.snare_target], [18.0, me.snare_target]], "时刻和目标")
	var quiet := true
	var other := 0
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			var held := rows.any(func(s: BattleEvent) -> bool: return e.time >= s.time and e.time < s.time + BranchSnare.HOLD)
			if held and e.get_int(&"uid") == me.snare_target:
				quiet = false
			elif held:
				other += 1
	t.check(quiet and other > 0, "停着的 2 秒里它不出手，别的照常")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("snare"), 20.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	var names := {}
	for item in board.items():
		names[item.uid] = item.def.display_name
	var text: Array = BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "合抱老树"], [names]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(text.any(func(x: String) -> bool: return x.contains("枝条缠住了%s" % names[me.snare_target])), "战记写明缠住哪把")
	t.eq(_rows(BattleSim.run(Trio._player(c, [], 9000.0), foe, Trio._rng("snare"), 20.0), BranchSnare.EFFECT).size(), 0, "没有武器：一次都不缠")
	var plain := BattleInputCodec.encode(Trio._player(c, ["knife"], 100.0), [] as Array[AbilityRule], {})
	t.check(not plain.has("snares") and not plain.has("snare_target") and not plain.has("hive_sting"), "平常的战斗包不多字段")


## 只挨打的熊：[param hp] 血、一群蜂 2 点
static func _bear(c: TestSupport.Content, hp := 1000.0) -> CombatantSpec:
	var foe := Trio._player(c, [], hp)
	foe.hive_sting = StatMath.from_float(HiveSwarm.STING)
	return foe


static func _hitter(damage: float, seconds: float, type: StringName = DamageTypes.PHYSICAL) -> CombatantSpec:
	var hit := H._damage(damage)
	hit.damage_type = type
	return H._spec(9000, [H._compiled(1, "stick", {}, [H._rule(OnSchedule.new(), H._cooldown(seconds), [hit])])])


static func run_hive_steps(t: TestCase) -> void:
	t.begin("MAP06-D · 蜂群：一口气掉三成放三群；每一成只放一次，回血后再掉不重放；每群每秒 2 点，不吃格挡，护甲吸收")
	var c := _c()
	var r := BattleSim.run(_hitter(300.0, 5.0), _bear(c), Trio._rng("hive"), 9.5)
	var out := _rows(r, HiveSwarm.EFFECT, &"out")
	t.eq(out.map(func(e: BattleEvent) -> Array: return [StatMath.to_float(e.time), e.get_int(&"count"), e.get_int(&"flying")]), [[5.0, 3, 3]], "5 秒那一下掉三成：三群")
	t.eq(_stings(r), [[6.0, 6.0], [7.0, 6.0], [8.0, 6.0], [9.0, 6.0]], "之后每秒叮 3 × 2 点")
	var bear := CombatantRuntime.from_spec(_bear(c), 1)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_hitter(1.0, 99.0), 0), bear, Trio._rng("steps"))
	var steps: Array = []
	for hit: int in [150, 100, -200, 100, 100, 100]:     # 850（1 成）→ 750（第 2 成）→ 回到 950 → 850 → 750（都放过了）→ 650（第 3 成）
		if hit > 0:
			DamageResolver.deal(ctx, bear, StatMath.from_float(hit), DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.EFFECT, "test")
		else:
			bear.heal(ctx, StatMath.from_float(-hit))
		steps.append(bear.hive.released)
	t.eq(steps, [1, 2, 2, 2, 2, 3], "回血后再掉过同一成不重放")
	DamageResolver.deal(ctx, bear, StatMath.from_float(5000), DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.EFFECT, "test")
	t.eq(bear.hive.released, 3, "打死的那一下不再放")
	var guarded := _hitter(300.0, 5.0)
	guarded.baseline = StatSet.new()
	guarded.baseline.ensure(BattleStats.BLOCK).add_flat(StatMath.from_float(50))
	t.eq(_stings(BattleSim.run(guarded, _bear(c), Trio._rng("hive"), 7.5)), [[6.0, 6.0], [7.0, 6.0]], "格挡 50 也照叮")
	guarded.baseline.ensure(BattleStats.MAX_ARMOR).add_flat(StatMath.from_float(100))
	var armored := BattleSim.run(guarded, _bear(c), Trio._rng("hive"), 7.5)
	t.eq(armored.final.sides[0].resources.hp[0], 9000.0, "护甲吃得住")


static func _stings(r: BattleResult) -> Array:
	var out := []
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and String(e.payload.get("origin", "")) == HiveSwarm.ORIGIN:
			out.append([StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"amount"))])
	return out


static func run_hive_fire(t: TestCase) -> void:
	t.begin("MAP06-D · 火赶蜂：火焰攻击、【灼伤】各赶走一群，每秒最多一群；火焰反伤、物理不算；战记和战斗包")
	var c := _c()
	for row: Array in [[DamageTypes.FIRE, DamagePacket.Route.ATTACK, 1], [DamageTypes.FIRE, DamagePacket.Route.DOT, 1], [DamageTypes.FIRE, DamagePacket.Route.EFFECT, 0], [DamageTypes.PHYSICAL, DamagePacket.Route.ATTACK, 0]]:
		var bear := CombatantRuntime.from_spec(_bear(c), 1)
		var ctx := BattleContext.create(CombatantRuntime.from_spec(_hitter(1.0, 99.0), 0), bear, Trio._rng("fire"))
		DamageResolver.deal(ctx, bear, StatMath.from_float(300), DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.EFFECT, "test")
		var left: Array = []
		for at: float in [0.0, 0.5, 1.0, 2.5]:
			ctx.now = StatMath.from_float(at)
			DamageResolver.deal(ctx, bear, StatMath.from_float(1), row[0], 0, 0, row[1], "test")
			left.append(bear.hive.flying)
		t.eq(left, [2, 2, 1, 0] if row[2] == 1 else [3, 3, 3, 3], "%s 途径 %d：第 0、0.5、1、2.5 秒各一下" % [row[0], row[1]])
		if row[2] == 1:
			t.eq(bear.hive.due, -1, "赶光了就不叮")
	var me := _hitter(60.0, 0.7, DamageTypes.FIRE)
	var foe := _bear(c)
	var r := BattleSim.run(me, foe, Trio._rng("hive"), 30.0)
	var driven := _rows(r, HiveSwarm.EFFECT, &"driven")
	var gaps := true
	for i in range(1, driven.size()):
		gaps = gaps and driven[i].time - driven[i - 1].time >= StatMath.ONE
	t.check(driven.size() >= 3 and gaps, "整场火焰攻击：赶走 %d 群，相邻两次至少隔 1 秒" % driven.size())
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("hive"), 30.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	var text: Array = BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "熊"], [{}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(text.any(func(x: String) -> bool: return x.contains("蜂巢里飞出")) and text.any(func(x: String) -> bool: return x.contains("火赶走一群蜂")), "战记写明放蜂和赶蜂")
	t.eq(UiText.t("meter.fx.hive_swarm"), "蜂群", "伤害统计里叫蜂群")


static func run_numbers(t: TestCase) -> void:
	t.begin("MAP06-D · 首领数值：老树生命约 2160、格挡约 3、横扫 70；熊生命约 1728、格挡约 2、熊掌 74；敌情各写自己那条")
	var c := _c()
	for row: Array in [[&"elder_tree", 2160.0, 3.0, 70.0, 2.6], [&"hive_bear", 1728.0, 2.0, 74.0, 3.0]]:
		var spec := Bosses._foe(c, row[0], TIER, 0)
		t.check(absf(StatMath.to_float(spec.max_hp) - row[1]) <= 6.0, "%s 生命 %s" % [row[0], StatMath.to_float(spec.max_hp)])
		t.check(absf(StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK)) - row[2]) <= 0.1, "%s 格挡 %s" % [row[0], StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK))])
		t.eq(spec.items.size(), 1, "只有天生那一件")
		t.eq([StatMath.to_float(spec.items[0].stats.total_of(BattleStats.DAMAGE)), ((spec.items[0].rules[0] as AbilityRule).cadence as CooldownCadence).seconds], [row[3], row[4]], "伤害和冷却")
		t.eq([spec.snares, spec.hive_sting > 0], [row[0] == &"elder_tree", row[0] == &"hive_bear"], "各带各的规则")
		t.eq([BranchSnare.intel(spec) != "", HiveSwarm.intel(spec) != ""], [spec.snares, spec.hive_sting > 0], "敌情")


const SWORD := [["steel_twin_axes", Vector2i(3, 2)], ["steel_round_shield", Vector2i(0, 0)], ["leather_armor", Vector2i(5, 5)], ["link_pin", Vector2i(0, 6)]]
const SWORD_PACKED := [["steel_twin_axes", Vector2i(0, 0)], ["steel_round_shield", Vector2i(2, 0)], ["leather_armor", Vector2i(0, 3)], ["link_pin", Vector2i(2, 2)]]
const DAGGERS := [["steel_stiletto", Vector2i(0, 0)], ["steel_twin_blades", Vector2i(3, 0)], ["quenched_dagger", Vector2i(7, 0)]]
const FIRE := [["mage_staff", Vector2i(2, 2)], ["fire_crystal", Vector2i(0, 2)], ["fire_crystal", Vector2i(3, 2)], ["fire_crystal", Vector2i(0, 3)], ["leather_armor", Vector2i(5, 5)]]


static func _wins(c: TestSupport.Content, board: GridInventory, boss: StringName) -> int:
	var n := 0
	for i in FIGHTS:
		n += int(BattleSim.run(_me(board, 300.0), LightBoss.spec_of(Trio._build(c, boss, TIER, i)["content"], c), Trio._rng(["fight", i])).winner == 0)
	return n


static func run_two_kits(t: TestCase) -> void:
	t.begin("MAP06-D · 每名首领两套不同的包打得赢；同一把钢双斧，塞紧和散放对老树差得远")
	var c := _c()
	var tight := _wins(c, Bosses._board(t, c, SWORD_PACKED), BranchSnare.BOSS)
	var loose := _wins(c, Bosses._board(t, c, SWORD), BranchSnare.BOSS)
	@warning_ignore("integer_division")
	t.check(tight > FIGHTS / 2 and tight >= loose + FIGHTS / 2, "老树：塞紧赢 %d，散放赢 %d（各 %d 场）" % [tight, loose, FIGHTS])
	for row: Array in [[DAGGERS, BranchSnare.BOSS], [DAGGERS, HiveSwarm.BOSS], [FIRE, HiveSwarm.BOSS]]:
		var w := _wins(c, Bosses._board(t, c, row[0]), row[1])
		@warning_ignore("integer_division")
		t.check(w > FIGHTS / 2, "%s：带%s赢 %d / %d" % [row[1], row[0][0][0], w, FIGHTS])


## 林海正式开局（正常难度、小图）
static func _start(t: TestCase, c: TestSupport.Content, run_seed: int) -> GameFlow:
	var f := Wood._fresh(c)
	f.meta.grant_unlock(&"main:tangled_wood")
	var r := f.begin(f.chapter_of(WoodCore.CHAPTER), null, run_seed, [], null, [], Wood._normal(f), &"small")
	if r == null:
		t.check(false, "林海开局 %d" % run_seed)
		return null
	f.pick_spawn(r.map.entry_ids[0])
	S.settle(f)
	return f


## 开一局，首领点写成 [param boss]，直接站到它面前，停在战前准备
static func _facing(t: TestCase, boss: StringName) -> GameFlow:
	var f := _start(t, Base._content(), 300)
	if f == null:
		return null
	var r := f.run
	var core := WoodCore.core_node(r)
	core.content = EnemyPlacer.build_content(r.enemies.enemy(boss), r.pool, r.items, int(core.content.get("strength", TIER)), Trio._rng("core"), r.carry_rule)["content"]
	if r.board.free_cell_count() < 12:
		t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"war_pack"))), "垫一个包")
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	return f


static func run_choice(t: TestCase) -> void:
	t.begin("MAP06-D · 正式开局：三名首领机会一样，数值照设计；迹象各说各的；读档不换")
	var c := Base._content()
	var seen := {}
	var says := {&"elder_tree": ["往一个方向歪", "合抱老树", 2160.0], &"hive_bear": ["嗡嗡声", "驮蜂巢的熊", 1728.0], &"ring_counter": ["树桩", "数年轮的樵夫", 2760.0]}
	for s in 60:
		var f := _start(t, c, 100 + s)
		if f == null:
			continue
		var boss := WoodCore.boss_of(f.run)
		if not seen.has(boss):
			var want: Array = says[boss]
			var core := WoodCore.core_node(f.run)
			t.eq(f.run.sign_enemy, String(boss), "迹象记的是这一名")
			t.check(Signs.message(f.run, core, 1).contains(want[0]), "%s 的迹象" % boss)
			t.check(Signs.message(f.run, core, 2).contains(want[1]), "第二条写名字")
			var spec := EnemyKit.spec_of(core.content, f.run.enemies, f.run.pool, f.run.items, true)
			t.check(absf(StatMath.to_float(spec.max_hp) - float(want[2])) <= 30.0, "%s 生命 %s" % [boss, StatMath.to_float(spec.max_hp)])
			t.check(f.save() and f.continue_run() and WoodCore.boss_of(f.run) == boss, "读档不换首领")
			t.eq(f.run.sign_enemy, String(boss), "读档后迹象还在")
		seen[boss] = int(seen.get(boss, 0)) + 1
		f.run.dispose()
	t.eq(seen.size(), 3, "三名都出现（%s）" % [seen])
	for k in seen:
		t.check(int(seen[k]) >= 10, "%s 出现 %d / 60" % [k, seen[k]])
	S.cleanup(Wood.SLOT)


static func run_first_clear(t: TestCase) -> void:
	t.begin("MAP06-D · 打掉任意一名都计入缠根林海的核心胜利")
	for boss: StringName in WoodCore.BOSSES:
		var f := _facing(t, boss)
		if f == null:
			continue
		var r := f.run
		var core := WoodCore.core_node(r)
		r.events.pending_battle = {}
		r.events._settle_won(core, &"core", core.content)
		t.check(r.boss_cleared, "%s：记为打掉首领" % boss)
		f.resume()
		t.check(f.meta.core_clears.has(WoodCore.CHAPTER), "%s：首杀计入核心胜利" % boss)
		r.dispose()
	S.cleanup(Wood.SLOT)


static func run_marked_is_snared(t: TestCase) -> void:
	t.begin("MAP06-D · 一局里：战前标出的那把就是开战第一下缠的，挪动后跟着变；敌情写出名字；没有武器不标")
	var f := _facing(t, BranchSnare.BOSS)
	if f == null:
		return
	var r := f.run
	for item in r.board.items():
		if not r.board.acts_as_bag(item.def) and not item.is_pinned():
			r.board.remove(item.uid)
	var spec := r.events.pending_battle_spec()
	t.eq(Prebattle.snare_uid(r, spec, r.compile_player(true)), -1, "没有武器：不标")
	var knife := ItemInstance.create(r.items.get_def(&"knife"))
	var pin := ItemInstance.create(r.items.get_def(&"steel_stiletto"))
	t.check(r.board.try_add(pin) and r.board.try_add(knife), "放两把匕首，钢刺贴着角")
	var seen := {}
	for at in _spots(r.board, knife):
		r.board.remove(knife.uid)
		if not r.board.place(knife, at):
			continue
		var marked := Prebattle.snare_uid(r, spec, r.compile_player(true))
		seen[marked] = at
	t.check(seen.has(knife.uid) and seen.has(pin.uid), "匕首挪来挪去，标的那把跟着换")
	for uid: int in seen:
		r.board.remove(knife.uid)
		r.board.place(knife, seen[uid])
		var me := r.hooks.battle_player_spec()
		me.snare_target = r.hooks.snare_target(me)
		var rows := _rows(BattleSim.run(me, EnemyKit.spec_of(r.events.pending_battle["content"], r.enemies, r.pool, r.items), Trio._rng("marked"), 7.0), BranchSnare.EFFECT)
		t.eq(rows.map(func(e: BattleEvent) -> int: return e.get_int(&"target")), [uid], "标%s，第一下就缠它" % Names.of_item(r.board.get_item(uid)))
	r.dispose()
	S.cleanup(Wood.SLOT)


## [param item] 不转放得下的位置（连同它现在的）
static func _spots(board: GridInventory, item: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in board.size.y:
		for x in board.size.x:
			if board.can_place_def(item.def, Vector2i(x, y), 0, item.uid):
				out.append(Vector2i(x, y))
	return out


static func run_fought_target(t: TestCase) -> void:
	t.begin("MAP06-D · 真的开一场：战记里第一下缠的就是战前标的那把；战前屏、地图浮窗写同一把")
	var f := _facing(t, BranchSnare.BOSS)
	if f == null:
		return
	var r := f.run
	if BranchSnare.target_of(r.board, r.compile_player(true)) == 0:
		t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"knife"))), "补一把匕首")
	var marked := Prebattle.snare_uid(r, r.events.pending_battle_spec(), r.compile_player(true))
	t.check(marked > 0, "标得出一把")
	var title := Names.of_item(r.board.get_item(marked))
	var ahead := MapNode.new()     # 没走到的首领点：地图浮窗照样按此刻的背包写
	ahead.type = &"core"
	ahead.content = r.events.pending_battle["content"]
	t.check(preload("res://ui/game/core_intel_preview.gd").describe(r, ahead).contains("现在会先缠%s" % title), "地图浮窗写出%s" % title)
	var got: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _w: bool) -> void: got.append(res))
	r.events.start_pending_battle()
	t.eq(got.size(), 1, "打了一场")
	if got.size() == 1:
		var rows := _rows(got[0], BranchSnare.EFFECT)
		t.check(rows.is_empty() == ((got[0] as BattleResult).duration_sec() < 6.0), "打过 6 秒就缠")
		if not rows.is_empty():
			t.eq(rows[0].get_int(&"target"), marked, "第一下缠的就是标出的那把")
	r.dispose()
	S.cleanup(Wood.SLOT)
