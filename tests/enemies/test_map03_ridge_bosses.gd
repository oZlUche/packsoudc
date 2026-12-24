## MAP03-C：雷鸣山径的精英守山誓者、首领雷殿之主和【落雷】（设计稿 docs/plans/2026-12-23-map-03-thunder-ridge.md）——
## 劈谁由摆放定死（最高的金属物品，同一行取最左边）；那件往后停两秒；没有金属物品时伤害更重；
## 护板放最上面和主武器放最上面胜率差得远；三种行装都有得赢；重放、存档续玩一致；山顶首领换成雷殿之主，首杀算核心胜利
extends RefCounted

const Ridge := preload("res://tests/map/test_map03_thunder_ridge.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const LightBoss := preload("res://tests/enemies/light_boss.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://ui/game/core_intel_preview.gd")
const BOSS := &"thunder_sovereign"
const ELITE := &"ridge_oathkeeper"
const FIGHTS := 60
const HP := 450.0
const TIER := 3
## 同样三件东西，只换谁在最上面
const SHIELD_TOP := [["steel_round_shield", Vector2i(0, 0)], ["siege_hammer", Vector2i(0, 2)], ["steel_broadsword", Vector2i(4, 2)]]
const WEAPON_TOP := [["siege_hammer", Vector2i(0, 0)], ["steel_broadsword", Vector2i(4, 1)], ["steel_round_shield", Vector2i(5, 4)]]
const BONE := [["bone_greatsword", Vector2i(0, 0)], ["bone_broadsword", Vector2i(4, 1)], ["leather_armor", Vector2i(5, 3)]]
const WOOD := [["hardwood_spear", Vector2i(0, 0)], ["ironwood_broadsword", Vector2i(4, 1)], ["leather_armor", Vector2i(5, 3)]]
const BURST := [["warhammer", Vector2i(0, 0)], ["siege_hammer", Vector2i(3, 2)], ["knife", Vector2i(7, 0)]]
const LIGHT := [["steel_stiletto", Vector2i(0, 0)], ["steel_twin_blades", Vector2i(3, 0)], ["quenched_dagger", Vector2i(7, 0)]]


static func _board(t: TestCase, c: TestSupport.Content, kit: Array) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 7), 0, false)
	for row: Array in kit:
		t.check(board.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1]), "摆得下 %s" % str(row))
	return board


static func _compile(board: GridInventory, hp: float) -> CombatantSpec:
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": hp, "max_stamina": 160.0, "regen_stamina": 12.0}
	return BattleCompiler.compile(board, CompileInput.of(base))


static func _me(t: TestCase, c: TestSupport.Content, kit: Array, hp: float = HP) -> CombatantSpec:
	return _compile(_board(t, c, kit), hp)


static func _foe(c: TestSupport.Content, id: StringName, tier: int, i: int) -> CombatantSpec:
	return EnemyKit.spec_of(Trio._build(c, id, tier, i)["content"], c.enemies, c.pool, c.items)


static func _uid(board: GridInventory, id: StringName) -> int:
	for item in board.items():
		if item.def.id == id:
			return item.uid
	return 0


static func _phase(r: BattleResult, phase: StringName) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == ThunderFall.EFFECT and e.get_name(&"phase") == phase:
			out.append(e)
	return out


static func _wins(c: TestSupport.Content, me: CombatantSpec, id: StringName, tier: int) -> int:
	var w := 0
	for i in FIGHTS:
		if BattleSim.run(me, LightBoss.spec_of(Trio._build(c, id, tier, i)["content"], c), Trio._rng(["fight", i])).winner == 0:
			w += 1
	return w


static func run_target(t: TestCase) -> void:
	t.begin("MAP03-C · 落雷劈谁：最上面一行起第一件金属物品，同一行取最左边；木、骨、换下来的不算")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var board := _board(t, c, [["hardwood_spear", Vector2i(0, 0)], ["knife", Vector2i(6, 2)], ["round_shield", Vector2i(1, 2)]])
	t.eq(_compile(board, 100.0).top_metal, _uid(board, &"round_shield"), "同一行两件金属：左边那件；上面的木矛不算")
	board.get_item(_uid(board, &"round_shield")).set_benched(true)
	t.eq(_compile(board, 100.0).top_metal, _uid(board, &"knife"), "左边那件不参战：轮到右边")
	t.eq(_me(t, c, BONE).top_metal, 0, "没有金属物品：0")
	t.eq(_compile(GridInventory.new(Vector2i(3, 3), 0, false), 100.0).top_metal, 0, "空背包不报错")


static func run_strike(t: TestCase) -> void:
	t.begin("MAP03-C · 落雷的时刻：第 4 秒起每 5 秒一次，提前半秒预告；劈中那件的下一次出手整整晚 2 秒，别的不受影响")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var board := _board(t, c, [["longsword", Vector2i(0, 0)], ["knife", Vector2i(5, 3)]])
	var sword := _uid(board, &"longsword")
	var foe := Trio._player(c, [], 9000.0)
	var plain := BattleSim.run(_compile(board, 9000.0), foe, Trio._rng(1), 12.0)
	foe.thunder_damage = StatMath.from_float(20.0)
	var r := BattleSim.run(_compile(board, 9000.0), foe, Trio._rng(1), 12.0)
	t.eq(_phase(r, &"warn").map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [3.5, 8.5], "预告")
	t.eq(_phase(r, &"hit").map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [4.0, 9.0], "落下")
	t.check(_phase(r, &"hit").all(func(e: BattleEvent) -> bool: return e.side == 0 and e.get_int(&"target") == sword), "两次都劈最上面的长剑")
	var before := _fires(plain, sword)
	var after := _fires(r, sword)
	var first := before.filter(func(x: float) -> bool: return x < 4.0).size()
	t.eq(after.slice(0, first), before.slice(0, first), "落雷之前的出手不变")
	t.eq(snappedf(after[first] - before[first], 0.001), 2.0, "下一次出手晚 2 秒")
	t.check(after.all(func(x: float) -> bool: return not (x >= 4.0 and x < 6.0) and not (x >= 9.0 and x < 11.0)), "停住的时候一下没出 %s" % str(after))
	var knife := _uid(board, &"knife")
	t.eq(_fires(r, knife), _fires(plain, knife), "匕首照常")


static func _fires(r: BattleResult, uid: int) -> Array[float]:
	var out: Array[float] = []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			out.append(StatMath.to_float(e.time))
	return out


static func run_bare(t: TestCase) -> void:
	t.begin("MAP03-C · 没有金属物品：只有伤害，重一半；伤害是雷电，出处叫落雷")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var foe := Trio._player(c, [], 9000.0)
	foe.thunder_damage = StatMath.from_float(20.0)
	var got := {}
	for kit: String in ["金属", "无金属"]:
		var r := BattleSim.run(_me(t, c, [["knife", Vector2i(0, 0)]] if kit == "金属" else [["hardwood_spear", Vector2i(0, 0)]], 9000.0), foe, Trio._rng(1), 6.0)
		for e in r.log:
			if e.name == BattleEvent.DAMAGE and e.side == 0:
				got[kit] = [StatMath.to_float(e.get_int(&"amount")), e.get_name(&"type"), DamageMeter.label(DamageMeter.EFFECT, String(e.payload["origin"]))]
	t.eq(got, {"金属": [20.0, &"lightning", "落雷"], "无金属": [30.0, &"lightning", "落雷"]}, "一次落雷")


static func run_log_and_replay(t: TestCase) -> void:
	t.begin("MAP03-C · 战记写明劈中哪件；同一种子重打、战斗包存盘再重跑，结果逐项一致")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var board := _board(t, c, SHIELD_TOP)
	var me := _compile(board, HP)
	var foe := _foe(c, BOSS, TIER, 0)
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
	var r := BattleSim.run(me, foe, Trio._rng("replay"), 60.0)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	t.eq(BattleSim.run(me, foe, Trio._rng("replay"), 60.0).to_dict(), r.to_dict(), "同一种子重打：每条事件一样")
	var names := {}
	for item in board.items():
		names[item.uid] = item.def.display_name
	var text: Array = BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "雷殿之主"], [names]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(text.any(func(x: String) -> bool: return x.contains("落雷劈中钢圆盾，停 2 秒")), "劈中哪件")
	t.check(text.any(func(x: String) -> bool: return x.contains("落雷将至，瞄准了钢圆盾")), "预告")
	t.check(text.any(func(x: String) -> bool: return x.contains("落雷") and x.contains("雷电")), "伤害那一行写落雷")


static func run_boss(t: TestCase) -> void:
	t.begin("MAP03-C · 雷殿之主：落雷伤害 = 重锤一下的六成；战前敌情写出规则；别的敌人没有落雷")
	var c := TestSupport.load_content("free_mode", ["carry"])
	for tier in 4:
		for i in 10:
			var built := Trio._build(c, BOSS, tier, i)
			var ids := Trio._ids(built["content"])
			if not (ids.has("thunder_maul") and ids.has("chain_mail")) or int(built["dropped"]) > 0:
				t.check(false, "档位 %d 种子 %d 缺招牌：%s" % [tier, i, str(ids)])
	var spec := _foe(c, BOSS, TIER, 0)
	t.eq(snappedf(StatMath.to_float(spec.thunder_damage), 0.1), 24.0, "40 的六成")
	t.check(StatsStrip.specials_of(spec).any(func(x: String) -> bool: return x.begins_with("落雷：") and x.contains("最高的金属物品") and x.contains("24 点雷电")), "敌情那一行")
	t.eq(ThunderFall.intel(_foe(c, ELITE, 2, 0)), "", "守山誓者没有")


static func run_placement(t: TestCase) -> void:
	t.begin("MAP03-C · 打雷殿之主：同样三件东西，护板在最上面比主武器在最上面多赢一大截；金属、骨、木、高爆发都有得赢")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var shield := _wins(c, _me(t, c, SHIELD_TOP), BOSS, TIER)
	var weapon := _wins(c, _me(t, c, WEAPON_TOP), BOSS, TIER)
	@warning_ignore("integer_division")
	var gap := FIGHTS * 3 / 10
	t.check(shield >= weapon + gap, "护板在上赢 %d，主武器在上赢 %d（各 %d 场）" % [shield, weapon, FIGHTS])
	for kit: Array in [["骨", BONE], ["木", WOOD], ["高爆发", BURST]]:
		var w := _wins(c, _me(t, c, kit[1]), BOSS, TIER)
		t.check(w > 0 and w < FIGHTS, "%s：赢 %d / %d" % [kit[0], w, FIGHTS])


static func run_elite(t: TestCase) -> void:
	t.begin("MAP03-C · 守山誓者：格挡很高、出手很慢；一下很重的武器打得过，很多下轻的打不动")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var spec := _foe(c, ELITE, 2, 0)
	t.check(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK) >= StatMath.from_float(10.0), "格挡不低于 10")
	var heavy := _wins(c, _me(t, c, BURST, 300.0), ELITE, 2)
	var light := _wins(c, _me(t, c, LIGHT, 300.0), ELITE, 2)
	@warning_ignore("integer_division")
	var gap := FIGHTS / 2
	t.check(heavy >= light + gap, "重武器赢 %d，轻武器赢 %d（各 %d 场）" % [heavy, light, FIGHTS])


static func run_map(t: TestCase) -> void:
	t.begin("MAP03-C · 山径的敌人：山顶一定是两名首领之一，首领不在别处；守山誓者只在精英点；普通点抽不到这两个")
	var elites := 0
	for scale: StringName in Ridge.ROWS:
		var wrong: Array = []
		for run_seed in range(1, 13):
			var f := Ridge._fresh(Base._content())
			f.meta.grant_unlock(&"main:thunder_ridge")
			var r := Ridge._begin(f, scale, run_seed)
			for n in r.map.node_ids():
				var node := r.map.get_node(n)
				var id := StringName(String(node.content.get("enemy", "")))
				if (node.type == &"core") != (id in RidgeCore.BOSSES) or id == ELITE and node.type != &"elite":
					wrong.append([run_seed, n, node.type, id])
				elites += 1 if id == ELITE else 0
			S.cleanup(Ridge.SLOT)
		t.eq(wrong, [], "%s：12 个种子" % scale)
	t.check(elites > 0, "守山誓者出现了 %d 次" % elites)


static func run_first_clear(t: TestCase) -> void:
	t.begin("MAP03-C · 正式入口：出征到山顶，战前存档续玩，打赢雷殿之主；首杀记进核心胜利")
	var done := false
	var c := Base._content()
	for run_seed in range(1, 40):
		var f := Ridge._fresh(c)
		f.meta.grant_unlock(&"main:thunder_ridge")
		var r := Ridge._begin(f, &"small", run_seed)
		if RidgeCore.boss_of(r) != BOSS:     # RIDGE-BOSS-02：这一局是雷羽母鹫
			S.cleanup(Ridge.SLOT)
			continue
		var core := -1
		for n in r.map.node_ids():
			if r.map.get_node(n).type == &"core":
				core = n
		var content: Dictionary = r.map.get_node(core).content.duplicate(true)
		f.save()
		var g := S.flow(c, Ridge.SLOT, 10000.0, null, true)
		g.chapters = f.chapters
		g.meta = f.meta
		if not g.continue_game():
			S.cleanup(Ridge.SLOT)
			continue
		for id: StringName in [&"war_pack", &"bone_greatsword", &"bone_broadsword"]:
			S.activate(g.run, id)
		if not _climb(g, core) or not g.meta.core_clears.has(&"thunder_ridge"):
			S.cleanup(Ridge.SLOT)
			continue
		t.eq(str(g.run.map.get_node(core).content.get("items")), str(content.get("items")), "续玩后山顶那位的行装没变")
		var foe := EnemyKit.spec_of(content, r.enemies, r.pool, r.items)
		done = true
		t.check(foe.thunder_damage > 0, "种子 %d：山顶那位带落雷" % run_seed)
		t.eq(g.meta.core_clears.count(&"thunder_ridge"), 1, "首杀记一次")
		S.cleanup(Ridge.SLOT)
		break
	t.check(done, "走通一趟")


## 顺着单向路走到 [param core]（[method S.walk_to] 从终点倒着量，过不了单向路）
static func _climb(f: GameFlow, core: int) -> bool:
	for step in 30:
		if f.run.travel.current_id == core:
			return true
		var best := -1
		var near := 99
		for n in f.run.travel.available_moves():
			if f.run.map.get_node(n).type == &"extract":
				continue     # 走到撤离点会直接撤走
			var d := int(MapNavigator.distance_map(f.run.map, n).get(core, 99))
			if d < near:
				near = d
				best = n
		if best < 0 or not f.step_to(best):
			return false
		S.settle(f)
	return false
