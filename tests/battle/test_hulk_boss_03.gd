## HULK-BOSS-03 船底的合唱（设计稿 docs/plans/2026-12-24-third-bosses.md「船底的合唱」）——
## 三种船身的涨水先后、泡着的慢四成同时耗耐减半、空列少声音的上限、歌声越来越大；敌情和开战一致；泡过水的谱子
extends RefCounted

const D := preload("res://tests/battle/test_map07_d_bosses.gd")
const W := preload("res://tests/battle/test_wood_boss_03.gd")
const U := preload("res://tests/battle/test_unique_01.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Hull := preload("res://tests/run/test_map07_hull.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const S := preload("res://tests/run/flow_support.gd")
const BOSS := HullChoir.BOSS


static func _boss(c: TestSupport.Content, hp := 90000.0) -> CombatantSpec:
	var foe := Bosses._foe(c, BOSS, D.TIER, 0)
	if hp > 0.0:
		foe.max_hp = StatMath.from_float(hp)
	return foe


static func _floods(r: BattleResult) -> Array[BattleEvent]:
	return D._rows(r).filter(func(e: BattleEvent) -> bool: return e.payload.has("flood"))


static func run_order(t: TestCase) -> void:
	t.begin("水先去低的一侧，经过中间再到高的一侧，来回走；放平从中间开始；每段多宽")
	var c := D._c()
	var board := W._grid(t, c, Vector2i(8, 5), [["knife", Vector2i(0, 0)], ["steel_twin_axes", Vector2i(2, 0)], ["shortsword", Vector2i(7, 0)]])
	var me := D._me(board, 90000.0)
	t.eq(HullChoir.parts_of(board).map(func(b: Rect2i) -> int: return b.size.x), [3, 2, 3], "8 列分 3、2、3")
	var widths := {}
	for w in range(1, 10):
		widths[w] = HullChoir.parts_of(GridInventory.new(Vector2i(w, 2), 0, false)).map(func(b: Rect2i) -> int: return b.size.x)
	t.eq([widths[1], widths[2], widths[5], widths[6], widths[7]], [[0, 1, 0], [1, 0, 1], [2, 1, 2], [2, 2, 2], [2, 3, 2]], "两边一样宽")
	t.eq(HullChoir.plan(GridInventory.new(Vector2i(1, 2), 0, false), me, 0).size(), 2, "只有一列：水只来这一段")
	var want := {-1: [0, 3, 5, 3, 0, 3], 0: [3, 0, 3, 5, 3, 0], 1: [5, 3, 0, 3, 5, 3]}
	for low: int in want:
		var foe := _boss(c)
		HullChoir.aim(foe, board, me, low)
		var got := _floods(BattleSim.run(me, foe, Trio._rng("choir"), 25.0))
		t.eq(got.map(func(e: BattleEvent) -> int: return int(e.payload["flood"][0])), want[low], "船身 %d：头六次从第几列淹起" % low)
		t.eq(got.map(func(e: BattleEvent) -> int: return roundi(StatMath.to_float(e.time))), [4, 8, 12, 16, 20, 24], "每 4 秒一次")
	var axe := D._uid(board, &"steel_twin_axes")
	t.eq(HullChoir.plan(board, me, -1).map(func(b: Array) -> bool: return (b[4] as Array).has(axe)), [true, true, false, true], "斧子跨左、中两段，两边涨水都泡着")


static func run_wet(t: TestCase) -> void:
	t.begin("泡在水里：急速 −40% 和耗耐减半同时生效；没泡着的照旧；水走了就还原")
	var c := D._c()
	var board := W._grid(t, c, Vector2i(6, 5), [["steel_axe", Vector2i(0, 0)], ["steel_axe", Vector2i(4, 0)]])
	var uids := board.items().map(func(i: ItemInstance) -> int: return i.uid)
	var foe := _boss(c)
	var me := D._me(board, 90000.0)
	HullChoir.aim(foe, board, me, -1)
	var ctx := W._ctx(me, foe)
	var who: CombatantRuntime = ctx.sides[0]
	var trick := ctx.sides[1].trick as HullChoir
	var need := func(uid: int) -> int:
		for rt: RuleRuntime in who.rules:
			if rt.source_uid == uid and rt.rule.trigger.is_self_driven():
				for cost in rt.rule.effective_costs():
					if cost is ResourceCost:
						return (cost as ResourceCost).need(RuleContext.create(ctx, who, rt))
		return -1
	var full: int = need.call(uids[0])
	var haste := who.item_stat(uids[0], BattleStats.HASTE)
	t.check(full > 0, "斧子要耗耐")
	trick.resolve(ctx, ctx.sides[1])
	t.eq([need.call(uids[0]), need.call(uids[1])], [roundi(full / 2.0), full], "泡着的减半，另一把不变")
	t.eq([who.item_stat(uids[0], BattleStats.HASTE), who.item_stat(uids[1], BattleStats.HASTE)], [roundi(haste * 0.6), haste], "泡着的急速 −40%")
	trick.resolve(ctx, ctx.sides[1])
	t.eq([need.call(uids[0]), who.item_stat(uids[0], BattleStats.HASTE)], [full, haste], "水走了还原")


static func run_song(t: TestCase) -> void:
	t.begin("每 2 秒一声：第一声 36，每涨一次水 +5，最多 54；空一整列 −8，最多减两列")
	var c := D._c()
	for row: Array in [[[], 2], [[["steel_axe", Vector2i(0, 0)], ["steel_axe", Vector2i(2, 0)], ["knife", Vector2i(4, 0)]], 1]]:
		var board := W._grid(t, c, Vector2i(6, 5), row[0])
		var empty := range(6).filter(func(x: int) -> bool: return range(5).all(func(y: int) -> bool: return board.cell_uid(Vector2i(x, y)) == GridInventory.EMPTY_UID)).size()
		t.eq(HullChoir.empty_columns(board), empty, "空列")
		var foe := _boss(c)
		HullChoir.aim(foe, board, D._me(board), 0)
		t.eq(foe.trick_value, mini(2, empty), "少几个声音")
		for it in foe.items:
			it.stats.ensure(BattleStats.CRIT_CHANCE).base = 0
		var got := {}
		var r := BattleSim.run(D._me(GridInventory.new(Vector2i(2, 2), 0, false), 90000.0), foe, Trio._rng("song"), 28.0)
		for e in r.log:
			if e.name == BattleEvent.DAMAGE and e.side == 0:
				got[roundi(StatMath.to_float(e.time))] = StatMath.to_int(e.get_int(&"amount"))
		var less := 8 * mini(2, empty)
		t.eq([got.get(2), got.get(6), got.get(10), got.get(26)], [36 - less, 41 - less, 46 - less, 54 - less], "第 2、6、10、26 秒的一声")
	t.eq(HullChoir.empty_columns(null), 0, "没有背包")


static func run_text(t: TestCase) -> void:
	t.begin("敌情、战记，战斗包重跑一致")
	var c := D._c()
	var board := W._grid(t, c, Vector2i(6, 5), [["knife", Vector2i(0, 0)]])
	var me := D._me(board, 90000.0)
	var foe := _boss(c)
	HullChoir.aim(foe, board, me, -1)
	var text := FoeTrick.intel(foe)
	t.check(text.contains("每 4 秒") and text.contains("−40%") and text.contains("第一声 36") and text.contains("现在少 2 个声音，第一声 20"), text)
	var r := BattleSim.run(me, foe, Trio._rng("text"), 20.0)
	t.check(D._text(r, board).any(func(x: String) -> bool: return x.contains("第 1 次涨水") and x.contains(Names.of_item(board.items()[0]))), "战记写泡着谁")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("text"), 20.0, null)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")


static func run_in_run(t: TestCase) -> void:
	t.begin("一局里：三种船身各打一场，涨水先后和敌情一致；迹象；掉落")
	for total: int in [0, 4, 8]:
		var f := D._facing(t, BOSS, total)
		var r := f.run
		for id: StringName in [&"shortsword", &"knife"]:
			r.board.try_add(ItemInstance.create(r.items.get_def(id)))
		var low := HullModule.of(r).low()
		var spec := r.events.pending_battle_spec()
		var slid := r.battle_board()
		t.eq(spec.trick_blocks, HullChoir.plan(slid, r.compile_player(true), low), "敌情按滑过以后的背包，船身 %d" % low)
		t.eq(spec.trick_value, mini(2, HullChoir.empty_columns(slid)), "少几个声音")
		t.check(absf(StatMath.to_float(spec.max_hp) - 1010.0 * 2.4) <= 6.0, "生命 %s" % StatMath.to_float(spec.max_hp))
		var got: Array = []
		r.events.battle_finished.connect(func(_node: MapNode, res: BattleResult, _won: bool) -> void: got.append(res))
		r.player_baseline = CombatantBaseline.with_hp(20000)
		f.screen = GameFlow.Screen.PREBATTLE
		t.check(f.start_battle() and not got.is_empty(), "开战")
		for i in (mini(HullChoir.SHOWN, _floods(got[0]).size()) if not got.is_empty() else 0):
			t.eq(Array(_floods(got[0])[i].payload["flood"]), spec.trick_blocks[i % spec.trick_blocks.size()].slice(0, 4), "第 %d 次" % (i + 1))
		if total == 0:
			r.sign_enemy = String(BOSS)
			var core := HulkCore.core_node(r)
			t.check(Signs.message(r, core, 1).contains("船底下唱歌") and Signs.message(r, core, 2).contains("船底的合唱"), "两条迹象")
			var loot := r.enemies.enemy(BOSS).loot_chance
			t.eq([loot.get("figurehead", 0), loot.get("drowned_note", 0)], [1, 1], "掉落")
		r.dispose()
	S.cleanup(Hull.PREFIX)


static func run_note(t: TestCase) -> void:
	t.begin("泡过水的谱子：耐力不够时减半付、减半打；够的时候照旧；连一半都没有就等；断弦贴着的先走断弦")
	var db := U._db()
	var fight := func(kit: Array, stamina: float, regen: float) -> BattleResult:
		var board := U._board()
		for row: Array in kit:
			U._put(board, db, StringName(String(row[0])), row[1])
		var spec := U._spec(board, 200.0, stamina, regen)
		for it in spec.items:
			if it.tags.has(&"weapon"):
				it.stats.ensure(BattleStats.CRIT_CHANCE).base = 0
		return U._fight(spec, U._dummy(), 60.0)
	var with := [["greatsword", Vector2i(1, 0)], ["drowned_note", Vector2i(5, 0)]]
	var hits := func(fought: BattleResult) -> Array:
		return fought.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1).map(func(e: BattleEvent) -> int: return e.get_int(&"amount"))
	var r: BattleResult = fight.call(with, 18.0, 0.0)     # 一下 12：第一下付得起，第二下剩 6，付一半，第三下没有了
	var got: Array = hits.call(r)
	t.eq(got.size(), 2, "两下以后耐力空了")
	if got.size() == 2:
		t.check(absf(got[1] * 2.0 - got[0]) <= 2.0 * StatMath.ONE, "第二下伤害减半（%s）" % [got])
	t.eq(U._effect(r, "drowned_note").size(), 1, "只记第二下")
	t.eq((hits.call(fight.call([with[0]], 18.0, 0.0)) as Array).size(), 1, "没带：一下就停")
	t.eq(U._effect(fight.call(with, 500.0, 50.0), "drowned_note").size(), 0, "耐力够：照旧")
	var both: BattleResult = fight.call(with + [["snapped_string", Vector2i(0, 0)]], 18.0, 0.0)
	t.check(U._effect(both, "drowned_note").is_empty() and U._effect(both, "snapped_string").size() > 1, "贴着断弦的先付生命")
	var d := db.get_def(&"drowned_note")
	t.eq([d.cell_count(), d.weight, d.rarity, d.description, d.is_no_random_source()], [2, 1, 4, "", true], "两格、重 1、传说、说明空、搜不出来")
