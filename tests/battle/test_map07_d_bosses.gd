## MAP07-D 搁浅船骸两名首领（设计稿 docs/plans/2026-12-23-map-07-stranded-hulk.md「首领」）——
## 司锚人：每 8 秒砸占格最多的一列，战前标的和开战砸的是同一列，按船歪了以后的位置算；
## 涨潮夫人：每 6 秒水涨一行，最多 3 行，泡着的武器急速 −20%，打掉 25% 退一行；两名首领各有三套不同的包打得赢
extends RefCounted

const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const LightBoss := preload("res://tests/enemies/light_boss.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Hull := preload("res://tests/run/test_map07_hull.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const ANCHOR := &"anchor_warden"
const TIDE := &"tide_lady"
const TIER := 3
const FIGHTS := 40


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _uid(board: GridInventory, id: StringName) -> int:
	for item in board.items():
		if item.def.id == id:
			return item.uid
	return 0


static func _me(board: GridInventory, hp := 9000.0) -> CombatantSpec:
	return Bosses._compile(board, hp)


## 只挨打、带这一手的对手；[param hp] 生命。数照 [FoePrepare] 的算法填
static func _dummy(c: TestSupport.Content, board: GridInventory, me: CombatantSpec, trick: StringName, hp := 90000.0, low := 0) -> CombatantSpec:
	return _aim(Trio._player(c, [], hp), board, me, trick, low)


static func _aim(foe: CombatantSpec, board: GridInventory, me: CombatantSpec, trick: StringName, low := 0) -> CombatantSpec:
	foe.trick = trick
	if trick == &"anchor_drop":
		foe.trick_value = AnchorDrop.column_of(board, low)
		foe.trick_uids = AnchorDrop.weapons_on(board, me, foe.trick_value)
	elif trick == &"hull_choir":     # HULK-BOSS-03
		HullChoir.aim(foe, board, me, low)
	else:
		var wet := TideRise.reach(board, me)
		foe.trick_uids.assign(wet.keys())
		foe.trick_rows.assign(wet.values())
	return foe


static func _rows(r: BattleResult) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == FoeTrick.EFFECT:
			out.append(e)
	return out


static func _text(r: BattleResult, board: GridInventory) -> Array:
	var names := {}
	for item in board.items():
		names[item.uid] = item.def.display_name
	return BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "首领"], [names]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))


static func run_column(t: TestCase) -> void:
	t.begin("MAP07-D · 锚砸哪一列：占格最多的；一样多砸靠低舷的，放平时取左边；武器有一格在那一列就停，别的不停")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(5, 0)], ["steel_round_shield", Vector2i(4, 2)], ["shortsword", Vector2i(0, 0)]])
	var best := AnchorDrop.column_of(board, 0)
	var count := func(x: int) -> int:
		return range(board.size.y).filter(func(y: int) -> bool: return board.cell_uid(Vector2i(x, y)) != GridInventory.EMPTY_UID).size()
	t.check(range(board.size.x).all(func(x: int) -> bool: return count.call(x) <= count.call(best)), "第 %d 列占格最多" % best)
	var pair := Bosses._board(t, c, [["knife", Vector2i(1, 0)], ["knife", Vector2i(6, 0)]])
	t.eq([AnchorDrop.column_of(pair, -1), AnchorDrop.column_of(pair, 0), AnchorDrop.column_of(pair, 1)], [1, 1, 6], "两列一样多：左倾砸左、放平砸左、右倾砸右")
	t.eq([AnchorDrop.column_of(Bosses._board(t, c, []), 0), AnchorDrop.column_of(null, 0)], [-1, -1], "空背包不砸")
	var wide := Bosses._board(t, c, [["greatsword", Vector2i(2, 0)], ["steel_round_shield", Vector2i(4, 2)]])
	var sword := _uid(wide, &"greatsword")
	var me := _me(wide)
	for x in wide.size.x:
		var touches := range(wide.size.y).any(func(y: int) -> bool: return wide.cell_uid(Vector2i(x, y)) == sword)
		t.eq(AnchorDrop.weapons_on(wide, me, x), [sword] if touches else [], "第 %d 列：双手剑%s，盾不算" % [x, "有一格在" if touches else "不在"])
	wide.get_item(sword).set_benched(true)
	t.check(range(8).all(func(x: int) -> bool: return AnchorDrop.weapons_on(wide, _me(wide), x).is_empty()), "不参战的武器不算")


static func run_anchor_fight(t: TestCase) -> void:
	t.begin("MAP07-D · 抛锚：8 秒起每 8 秒一次，那一列上的武器停 2 秒，别的照常；没有武器的列砸空；战记、战斗包")
	var c := _c()
	var board := Bosses._board(t, c, [["shortsword", Vector2i(0, 0)], ["steel_round_shield", Vector2i(0, 3)], ["knife", Vector2i(6, 0)]])
	var me := _me(board)
	var foe := _dummy(c, board, me, &"anchor_drop")
	var sword := _uid(board, &"shortsword")
	t.eq(foe.trick_uids, [sword] as Array[int], "只有短剑在那一列")
	var r := BattleSim.run(me, foe, Trio._rng("anchor"), 25.0)
	var hits := _rows(r)
	t.eq(hits.map(func(e: BattleEvent) -> Array: return [StatMath.to_float(e.time), e.side, e.payload["stopped"]]), [[8.0, 0, [sword]], [16.0, 0, [sword]], [24.0, 0, [sword]]], "时刻、砸的一方、停下的")
	var quiet := true
	var other := 0
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and hits.any(func(s: BattleEvent) -> bool: return e.time >= s.time and e.time < s.time + AnchorDrop.HOLD):
			quiet = quiet and e.get_int(&"uid") != sword
			other += int(e.get_int(&"uid") != sword)
	t.check(quiet and other > 0, "停着的 2 秒短剑不出手，匕首照常（%d 下）" % other)
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("anchor"), 25.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	t.check(_text(r, board).any(func(x: String) -> bool: return x.contains("铁锚砸下来，%s停 2 秒" % board.get_item(sword).def.display_name)), "战记写明停哪把")
	var bare := Bosses._board(t, c, [["steel_round_shield", Vector2i(0, 0)], ["knife", Vector2i(6, 0)]])
	var miss := BattleSim.run(_me(bare), _dummy(c, bare, _me(bare), &"anchor_drop"), Trio._rng("anchor"), 9.0)
	t.eq(_rows(miss).map(func(e: BattleEvent) -> Array: return e.payload["stopped"]), [[]], "盾占的那一列：砸空")
	t.check(_text(miss, bare).any(func(x: String) -> bool: return x.contains("那一列没有武器")), "战记写砸空")


static func run_tide_rows(t: TestCase) -> void:
	t.begin("MAP07-D · 水从能用的最下面一行往上：每把武器第几行碰水，看它最低的一格；没有包的行不算；三行以上碰不到")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["shortsword", Vector2i(3, 3)], ["quenched_dagger", Vector2i(6, 5)], ["steel_round_shield", Vector2i(0, 5)]])
	var wet := TideRise.reach(board, _me(board))
	t.eq(TideRise.floor_of(board), 6, "七行的背包，最下面是第 6 行")
	for id: StringName in [&"knife", &"shortsword", &"quenched_dagger"]:
		var item := board.get_item(_uid(board, id))
		var low := 0
		for cell in item.cells():
			low = maxi(low, item.origin.y + cell.y)
		t.eq(int(wet.get(item.uid, 0)), 7 - low if low >= 4 else 0, "%s 最低一格在第 %d 行" % [id, low])
	t.check(not wet.has(_uid(board, &"steel_round_shield")), "盾不算")
	var packed := GridInventory.new(Vector2i(8, 7), 0, true)
	t.check(packed.place(ItemInstance.create(c.items.get_def(&"war_pack")), Vector2i(0, 0)) and packed.place(ItemInstance.create(c.items.get_def(&"knife")), Vector2i(0, 0)), "包在最上面")
	var end := TideRise.floor_of(packed)
	t.check(end >= 0 and end < 6 and packed.is_covered(Vector2i(0, end)) and not packed.is_covered(Vector2i(0, end + 1)), "从包的最下面一行起算（第 %d 行）" % end)
	t.eq(TideRise.floor_of(null), -1, "没有棋盘不报错")


static func run_tide_fight(t: TestCase) -> void:
	t.begin("MAP07-D · 涨潮：6 秒起每 6 秒一行，最多 3 行；泡着的武器急速 −20%，没泡的不变；战记、战斗包")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["quenched_dagger", Vector2i(6, 5)]])
	var me := _me(board)
	var foe := _dummy(c, board, me, &"tide_rise")
	var r := BattleSim.run(me, foe, Trio._rng("tide"), 31.0)
	t.eq(_rows(r).map(func(e: BattleEvent) -> Array: return [StatMath.to_float(e.time), e.side, e.get_int(&"water")]), [[6.0, 0, 1], [12.0, 0, 2], [18.0, 0, 3]], "涨到 3 行就停")
	var wet := _uid(board, &"quenched_dagger")
	var dry := _uid(board, &"knife")
	var rt := CombatantRuntime.from_spec(me, 0)
	var lady := CombatantRuntime.from_spec(foe, 1)
	var ctx := BattleContext.create(rt, lady, Trio._rng("wet"))
	var before := [rt.item_stat(wet, BattleStats.HASTE, StatMath.ONE), rt.item_stat(dry, BattleStats.HASTE, StatMath.ONE)]
	lady.trick.resolve(ctx, lady)
	t.eq([rt.item_stat(wet, BattleStats.HASTE, StatMath.ONE), rt.item_stat(dry, BattleStats.HASTE, StatMath.ONE)], [StatMath.mul(before[0], StatMath.from_float(0.8)), before[1]], "泡水的急速 ×0.8，干的不变")
	for i in 5:
		lady.trick.resolve(ctx, lady)
	t.eq([(lady.trick as TideRise).level, rt.item_stat(wet, BattleStats.HASTE, StatMath.ONE)], [3, StatMath.mul(before[0], StatMath.from_float(0.8))], "再涨也只有 3 行，不管被淹几格都是 −20%")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("tide"), 31.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	t.check(_text(r, board).any(func(x: String) -> bool: return x.contains("水涨到第 1 行，泡着")), "战记写第几行、泡着谁")
	var plain := BattleInputCodec.encode(Trio._player(c, ["knife"], 100.0), [] as Array[AbilityRule], {})
	t.check(not plain.has("trick_rows"), "平常的战斗包不多字段")


static func run_tide_back(t: TestCase) -> void:
	t.begin("MAP07-D · 退水：每打掉 25% 退一行，一下打掉 50% 退两行；没水时打掉的那一段不存着；回血后再掉不重退")
	var c := _c()
	var board := Bosses._board(t, c, [["quenched_dagger", Vector2i(6, 5)]])
	var me := _me(board)
	for row: Array in [
			[[3, 250], [2]], [[3, 240, 20], [3, 2]], [[3, 500], [1]], [[3, 760], [0]], [[1, 500], [0]],
			[[0, 250, 100], [0, 0]], [[3, 250, -250, 250], [2, 2, 2]], [[3, 5000], [3]]]:
		var lady := CombatantRuntime.from_spec(_dummy(c, board, me, &"tide_rise", 1000.0), 1)
		var rt := CombatantRuntime.from_spec(me, 0)
		var ctx := BattleContext.create(rt, lady, Trio._rng("back"))
		for i: int in row[0][0]:
			lady.trick.resolve(ctx, lady)
		var levels := []
		for hit: int in (row[0] as Array).slice(1):
			if hit > 0:
				DamageResolver.deal(ctx, lady, StatMath.from_float(hit), DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.EFFECT, "test")
			else:
				lady.heal(ctx, StatMath.from_float(-hit))
			levels.append((lady.trick as TideRise).level)
		t.eq(levels, row[1], "水 %d 行，生命 1000，依次 %s" % [row[0][0], (row[0] as Array).slice(1)])
		if levels.back() == 0:
			t.check(rt.slowed.is_empty(), "退干了就不慢")


static func run_numbers(t: TestCase) -> void:
	t.begin("MAP07-D · 首领数值：司锚人生命 2376、格挡 4、铁锚 83.2 / 3.2 秒；涨潮夫人生命 2172、格挡 1、水鞭 56 / 2 秒冰")
	var c := _c()
	for row: Array in [[ANCHOR, 2376.0, 4.0, 83.2, 3.2, &"anchor_drop"], [TIDE, 2172.0, 1.0, 56.0, 2.0, &"tide_rise"]]:
		var spec := Bosses._foe(c, row[0], TIER, 0)
		t.check(absf(StatMath.to_float(spec.max_hp) - row[1]) <= 6.0, "%s 生命 %s" % [row[0], StatMath.to_float(spec.max_hp)])
		t.check(absf(StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK)) - row[2]) <= 0.1, "%s 格挡 %s" % [row[0], StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK))])
		t.eq(spec.items.filter(func(it: CompiledItem) -> bool: return it.tags.has(&"weapon")).size(), 1, "武器只有手里那一件，别的是随身带的")
		var hand: CompiledItem = spec.items.filter(func(it: CompiledItem) -> bool: return it.tags.has(&"weapon"))[0]
		t.eq([snappedf(StatMath.to_float(hand.stats.total_of(BattleStats.DAMAGE)), 0.1), ((hand.rules[0] as AbilityRule).cadence as CooldownCadence).seconds, spec.trick], [row[3], row[4], row[5]], "伤害、冷却、本事")
		t.check(FoeTrick.intel(spec) != "", "敌情有一行")


## 摆法不同的几套包（同一批武器的两种摆法算一套）
const KITS := {
	"双手剑加盾": [["greatsword", Vector2i(2, 0)], ["steel_round_shield", Vector2i(0, 0)], ["leather_armor", Vector2i(5, 3)]],
	"三把匕首": [["steel_stiletto", Vector2i(0, 0)], ["steel_twin_blades", Vector2i(3, 0)], ["quenched_dagger", Vector2i(7, 0)]],
	"火法杖": [["mage_staff", Vector2i(2, 2)], ["fire_crystal", Vector2i(0, 2)], ["fire_crystal", Vector2i(3, 2)], ["fire_crystal", Vector2i(0, 3)], ["leather_armor", Vector2i(5, 5)]],
	"斧剑加盾": [["steel_axe", Vector2i(0, 0)], ["steel_broadsword", Vector2i(7, 0)], ["steel_round_shield", Vector2i(3, 0)]],
	"铁矛加盾": [["iron_spear", Vector2i(0, 0)], ["knife", Vector2i(7, 0)], ["steel_round_shield", Vector2i(3, 0)], ["leather_armor", Vector2i(3, 4)]],
}
## 船底的合唱对齐以后（BOSS-EVEN-01）生命 1010，照走完一张图的行装定的，上面几套开头的包打不动。
## 这几套取自 tools/sim/boss_sim.gd 的行装，从上到下、从左到右挨着摆
const LATE_KITS := {
	"碎骨重锤加盾": ["bonecrusher_maul", "steel_round_shield", "chain_mail", "steel_broadsword", "strong_salve", "strong_salve"],
	"细剑短刃": ["duelist_rapier", "silent_blade", "steel_round_shield", "chain_mail", "strong_salve", "strong_salve", "healing_draught"],
	"双斧": ["bloodoath_axe", "bone_battle_axe", "bloodlust_bracer", "steel_round_shield", "chain_mail", "strong_salve", "strong_salve"],
	"弯刀加盾": ["bloodsipper_scimitar", "steel_round_shield", "steel_axe", "chain_mail", "strong_salve", "strong_salve"],
	"小盾守誓剑": ["riposte_buckler", "steel_round_shield", "oathkeeper_sword", "chain_mail", "strong_salve", "salve"],
}
## 同一批武器：叠在一列 / 沉在最下面，对照上面散开、靠上的摆法
const STACKED := [["steel_axe", Vector2i(0, 0)], ["steel_broadsword", Vector2i(0, 3)], ["steel_round_shield", Vector2i(3, 0)]]
const SUNK := [["steel_axe", Vector2i(0, 4)], ["steel_broadsword", Vector2i(7, 4)], ["steel_round_shield", Vector2i(3, 0)]]


static func _wins(c: TestSupport.Content, board: GridInventory, boss: StringName) -> int:
	var n := 0
	var me := _me(board, 360.0 if boss == HullChoir.BOSS else 300.0)     # 六级的升级牌这里没有，用一点生命顶
	for i in FIGHTS:
		var foe := LightBoss.spec_of(Trio._build(c, boss, TIER, i)["content"], c)
		n += int(BattleSim.run(me, _aim(foe, board, me, foe.trick), Trio._rng(["fight", i])).winner == 0)
	return n


## 摆进第一个放得下的位置
static func _put(c: TestSupport.Content, board: GridInventory, id: StringName) -> bool:
	var inst := ItemInstance.create(c.items.get_def(id))
	for y in board.size.y:
		for x in board.size.x:
			if board.place(inst, Vector2i(x, y)):
				return true
	return false


static func run_three_kits(t: TestCase) -> void:
	t.begin("MAP07-D · 每名首领至少三套不同的包打得赢")
	var c := _c()
	for boss: StringName in HulkCore.BOSSES:
		var good := 0
		var kits: Dictionary = LATE_KITS if boss == HullChoir.BOSS else KITS
		for kit: String in kits:
			var board := GridInventory.new(Vector2i(8, 7), 0, false)
			var fits := true
			for row: Variant in kits[kit]:
				fits = (_put(c, board, StringName(String(row))) if row is String else board.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1])) and fits
			t.check(fits, "%s 摆得下" % kit)
			var w := _wins(c, board, boss)
			@warning_ignore("integer_division")
			good += int(w > FIGHTS / 2)
			print("  %s 对 %s：赢 %d / %d" % [boss, kit, w, FIGHTS])
		t.check(good >= 3, "%s：%d 套赢过半" % [boss, good])


static func run_layout_matters(t: TestCase) -> void:
	t.begin("MAP07-D · 同一批武器：叠在一列打司锚人、沉在最下面打涨潮夫人，都比散开靠上的打得慢")
	var c := _c()
	for row: Array in [[ANCHOR, STACKED], [TIDE, SUNK]]:
		var dealt := []
		for kit: Array in [KITS["斧剑加盾"], row[1]]:
			var board := Bosses._board(t, c, kit)
			var me := _me(board)
			var foe := EnemyKit.spec_of(Trio._build(c, row[0], TIER, 0)["content"], c.enemies, c.pool, c.items)
			foe.max_hp = StatMath.from_float(90000.0)
			var r := BattleSim.run(me, _aim(foe, board, me, foe.trick), Trio._rng("layout"), 60.0)
			dealt.append(90000.0 - float(r.final.sides[1].resources.hp[0]))
		print("  %s 一分钟打掉：散开靠上 %d，另一种 %d" % [row[0], dealt[0], dealt[1]])
		t.check(dealt[1] < dealt[0] * 0.92, "%s：摆法差得出来" % row[0])


## 船骸正式开局，首领点写成 [param boss]，站到它面前，停在战前准备；行动钟在 [param total]
static func _facing(t: TestCase, boss: StringName, total: int) -> GameFlow:
	var f := Hull._start()
	var r := f.run
	var core := HulkCore.core_node(r)
	core.content = EnemyPlacer.build_content(r.enemies.enemy(boss), r.pool, r.items, int(core.content.get("strength", TIER)), Trio._rng("core"), r.carry_rule)["content"]
	if r.board.free_cell_count() < 12:
		t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"war_pack"))), "垫一个包")
	r.travel.clock.total = total
	r.travel.start_at(core.id)
	r.travel.clock.total = total
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	return f


static func run_marked_is_hit(t: TestCase) -> void:
	t.begin("MAP07-D · 一局里：三种船身下，战前写的那一列、那几把，和开战第一锚砸的一样，按滑过以后的位置算；挪动跟着变")
	for total: int in [0, 4, 8]:
		var f := _facing(t, ANCHOR, total)
		var r := f.run
		for id: StringName in [&"shortsword", &"knife"]:
			r.board.try_add(ItemInstance.create(r.items.get_def(id)))
		var low := HullModule.of(r).low()
		t.eq(low, {0: -1, 4: 0, 8: 1}[total], "船身")
		var spec := r.events.pending_battle_spec()
		var slid := r.battle_board()
		t.eq([spec.trick_value, spec.trick_uids], [AnchorDrop.column_of(slid, low), AnchorDrop.weapons_on(slid, r.compile_player(true), spec.trick_value)], "敌情按滑过以后的背包")
		var names := spec.trick_uids.map(func(u: int) -> String: return Names.of_item(r.board.get_item(u)))
		t.check(names.all(func(n: String) -> bool: return FoeTrick.intel(spec).contains(n)), "敌情写出 %s" % [names])
		var got: Array = []
		r.events.battle_finished.connect(func(_node: MapNode, res: BattleResult, _won: bool) -> void: got.append(res))
		r.player_baseline = CombatantBaseline.with_hp(20000)
		f.screen = GameFlow.Screen.PREBATTLE
		t.check(f.start_battle(), "开战")
		if not got.is_empty():
			var first := _rows(got[0])
			t.check(not first.is_empty() and first[0].get_int(&"column") == spec.trick_value and Array(first[0].payload["stopped"]) == Array(spec.trick_uids), "第一锚砸的就是标的那列")
		else:
			t.check(false, "没拿到战斗结果")
		r.dispose()
	S.cleanup(Hull.PREFIX)


static func run_choice(t: TestCase) -> void:
	t.begin("MAP07-D · 正式开局：三名首领机会一样，迹象各说各的，读档不换；打掉任意一名都计入核心胜利")
	var c := Base._content()
	var seen := {}
	var says := {ANCHOR: ["铁链", "司锚人"], TIDE: ["水印", "涨潮夫人"], HullChoir.BOSS: ["船底下唱歌", "船底的合唱"]}
	for s in 60:
		var f := S.flow(c, Hull.PREFIX)
		f.chapters = GameFlow.load_chapters()
		f.skip_prologue()
		f.meta.grant_unlock(&"main:stranded_hulk")
		var hulk := f.chapter_of(HulkCore.CHAPTER)
		var gear: DifficultyDef = f.available_difficulties()[0]
		var r := f.begin(hulk, null, 100 + s, [], null, [], gear, &"small")
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
		var boss := HulkCore.boss_of(r)
		if not seen.has(boss):
			var core := HulkCore.core_node(r)
			if gear.intel_range <= 0:
				t.eq(r.sign_enemy, String(boss), "迹象记的是这一名")
				t.check(Signs.message(r, core, 1).contains(says[boss][0]), "%s 的迹象" % boss)
				t.check(Signs.message(r, core, 2).contains(says[boss][1]), "第二条写名字")
			t.check(f.save() and f.continue_run() and HulkCore.boss_of(f.run) == boss, "读档不换首领")
			r = f.run
			core = HulkCore.core_node(r)
			r.events._settle_won(core, &"core", core.content)
			t.check(r.boss_cleared, "%s：记为打掉首领" % boss)
			f.resume()
			t.check(f.meta.core_clears.has(HulkCore.CHAPTER), "%s：首杀计入核心胜利" % boss)
		seen[boss] = int(seen.get(boss, 0)) + 1
		f.run.dispose()
	t.eq(seen.size(), 3, "三名都出现（%s）" % [seen])
	for k in seen:
		t.check(k in HulkCore.BOSSES and int(seen[k]) >= 10, "%s 出现 %d / 60" % [k, seen[k]])
	S.cleanup(Hull.PREFIX)
