## RUINS-FOE-01：废墟普通战斗里的三种敌人（设计稿 docs/plans/2026-12-23-hunters-and-ruins-foes.md 下半）——
## 顺手的：摸钱、赢了还你、输了没了；数数的人：每第四次武器命中不算；堵门的：前 6 秒减半、之后多挨；胜负排序和拾荒者不同
extends RefCounted

const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Locals := preload("res://tests/enemies/test_hunter_02_locals.gd")
const Hunt := preload("res://tests/run/test_ridge_hunter_01.gd")
const IDS := [&"coin_snatcher", &"tally_man", &"door_jammer"]
const FIGHTS := 60


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


## 不会倒的 [param who]
static func _foe(c: TestSupport.Content, who: StringName) -> CombatantSpec:
	return Locals._foe(c, who)


## 他挨的每一下：[时刻, 伤害, 被取消]
static func _hits(r: BattleResult) -> Array:
	var out: Array = []
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			out.append([StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"amount") + maxi(0, e.get_int(&"absorbed"))), e.get_bool(&"cancelled"), e.get_int(&"uid")])
	return out


static func run_data(t: TestCase) -> void:
	t.begin("RUINS-FOE-01 · 只在废墟的普通战斗里、深浅都有；四档都带着自己的武器")
	var c := _c()
	for id: StringName in IDS:
		var rows := c.pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return e.enemy == id)
		t.eq(rows.size(), 1, "%s 在标准废墟池" % id)
		t.eq([rows[0].node_types, rows[0].kinds.size()], [[&"battle"] as Array[StringName], 0], "%s 只在普通战斗，不分深浅" % id)
		var sig: StringName = c.enemies.enemy(id).signature[0]
		for tier in 4:
			var built := Trio._build(c, id, tier, tier)
			t.check(Trio._ids(built["content"]).has(String(sig)), "%s 第 %d 档带着 %s" % [id, tier, sig])
	for other in ["thunder_ridge", "clockwork", "sunken_mine", "hunters"]:
		var pool := load("res://data/enemy_pools/%s.tres" % other) as EnemyPool
		t.check(not pool.entries.any(func(e: EnemyPoolEntry) -> bool: return IDS.has(e.enemy)), "%s 里没有" % other)


static func run_tally(t: TestCase) -> void:
	t.begin("RUINS-FOE-01 · 数数的人：武器每第四次命中不算；流血不数也照掉血；状态栏上的数跟着走")
	var c := _c()
	var r := BattleSim.run(Trio._player(c, ["knife"], 90000.0), _foe(c, &"tally_man"), Trio._rng(1), 12.0)
	var hits := _hits(r)
	t.check(hits.size() >= 12, "打了 %d 下" % hits.size())
	for i in hits.size():
		t.eq(hits[i][2], i % 4 == 3, "第 %d 下" % (i + 1))
	var marks: Array = []
	for e in r.log:
		if e.name in [BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED] and e.get_name(&"buff") == FourthHit.MARK:
			marks.append(e.get_int(&"stacks"))
	t.eq(marks.slice(0, 8), [1, 2, 3, 0, 1, 2, 3, 0], "头上的数")
	var bleeding := _hits(BattleSim.run(Trio._player(c, ["cleaver"], 90000.0), _foe(c, &"tally_man"), Trio._rng(1), 30.0))
	var weapon := bleeding.filter(func(h: Array) -> bool: return h[3] != 0)
	var dots := bleeding.filter(func(h: Array) -> bool: return h[3] == 0)
	t.check(dots.size() > 0 and dots.all(func(h: Array) -> bool: return not h[2]), "流血 %d 跳都算" % dots.size())
	t.eq(range(weapon.size()).filter(func(i: int) -> bool: return weapon[i][2] != (i % 4 == 3)), [], "夹着流血，武器还是数到四")


static func run_door(t: TestCase) -> void:
	t.begin("RUINS-FOE-01 · 堵门的：6 秒前伤害减半，6 秒起多 25%；图标换一格，战记写一行")
	var c := _c()
	var foe := _foe(c, &"door_jammer")
	var r := BattleSim.run(Trio._player(c, ["longsword"], 90000.0), foe, Trio._rng(1), 20.0)
	foe.trick = &""
	var bare := BattleSim.run(Trio._player(c, ["longsword"], 90000.0), foe, Trio._rng(1), 20.0)
	var a := _hits(r)
	var b := _hits(bare)
	t.eq(a.size(), b.size(), "下数一样")
	for i in a.size():
		t.check(absf(a[i][1] / b[i][1] - (0.5 if a[i][0] < 6.0 else 1.25)) < 0.02, "%.1f 秒：%s 对 %s" % [a[i][0], a[i][1], b[i][1]])
	var notes := Locals._notes(r)
	t.eq([notes.size(), StatMath.to_float(notes[0].time)], [1, 6.0], "第 6 秒掉一次")
	var marks: Array = []
	for e in r.log:
		if e.name in [BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED] and FoeTrick.is_mark(e.get_name(&"buff")):
			marks.append([String(e.get_name(&"buff")), e.get_int(&"stacks"), StatMath.to_float(e.time)])
	t.eq(marks, [["foe_door", 1, 0.0], ["foe_door", 0, 6.0], ["foe_door_open", 1, 6.0]], "图标")
	for text: String in [FoeTrick.message(notes[0], func(_u: int) -> String: return ""), FoeTrick.intel(_foe(c, &"door_jammer"))]:
		t.check(text != "" and not text.contains("%d"), text)


## 真开一局打一场，返回 [开战前的钱, 打完的钱, 摸走的, 摸钱那笔账]
static func _brawl(c: TestSupport.Content, coins: int, hp: float, hp_me: int) -> Array:
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword"] as Array[StringName], {}, [] as Array[StringName])
	s.pick_spawn(s.map.entry_ids[0])
	s.player_baseline = CombatantBaseline.with_hp(hp_me)
	s.wallet.earn(coins - s.wallet.balance)
	var content: Dictionary = Trio._build(c, &"coin_snatcher", 1, 1)["content"]
	EnemyKit.stamp_hp(content, hp)
	var moves: Array = []
	s.wallet.changed.connect(func(_b: int, delta: int, why: StringName) -> void:
		if why == FoePrepare.SNATCHED:
			moves.append(delta))
	var before := s.wallet.balance
	var won := s.events.fight_content(s.current_node(), &"battle", content)
	var spec := s.events.last_battle["enemy"] as CombatantSpec
	var out := [before, s.wallet.balance, spec.trick_value, moves, won]
	s.dispose()
	return out


static func run_coins(t: TestCase) -> void:
	t.begin("RUINS-FOE-01 · 顺手的：一下 2 金、一场 20 封顶；赢了一分不少还多 5；输了没了；钱不够摸到见底；没钱照打")
	var c := _c()
	var foe := _foe(c, &"coin_snatcher")
	foe.trick_value = 20
	var r := BattleSim.run(Trio._player(c, [], 90000.0), foe, Trio._rng(1), 30.0)
	t.eq(CoinGrab.total_of(r), 20, "封顶")
	t.eq(Locals._notes(r).map(func(e: BattleEvent) -> int: return e.get_int(&"total")), range(2, 21, 2), "一下 2 金，记十行")
	foe.trick_value = 3
	t.eq(CoinGrab.total_of(BattleSim.run(Trio._player(c, [], 90000.0), foe, Trio._rng(1), 30.0)), 3, "兜里 3 金：摸 2 再摸 1")
	var won := _brawl(c, 40, 0.5, 2000)
	t.eq([won[4], won[2], won[3]], [true, 20, [5]], "赢了：摸走的都还，另加 5 金")
	t.check(won[1] >= won[0] + 5, "打完 %d，开战前 %d" % [won[1], won[0]])
	var lost := _brawl(c, 40, 50.0, 400)
	t.eq([lost[4], lost[3]], [false, [-20]], "输了：20 金没了")
	t.eq(lost[1], 20, "剩 20")
	var broke := _brawl(c, 0, 50.0, 400)
	t.eq([broke[4], broke[1], broke[2], broke[3]], [false, 0, 0, []], "没钱：照打，不扣成负数")


static func run_order(t: TestCase) -> void:
	t.begin("RUINS-FOE-01 · 三套行装各打 60 场：谁好打谁难打，和拾荒者排得不一样")
	var c := _c()
	var kits := {"出手快": ["knife", "knife", "leather_armor"], "剑盾": ["shortsword", "round_shield"], "出手重": ["warhammer", "leather_armor"]}
	var table := {}
	for id: StringName in [&"raider"] + IDS:
		var row: Array = []
		for kit: String in kits:
			var me := Trio._player(c, kits[kit], 140.0)
			var n := 0
			for i in FIGHTS:
				var foe := EnemyKit.spec_of(Trio._build(c, id, 1, i)["content"], c.enemies, c.pool, c.items)
				foe.trick_value = 20
				if BattleSim.run(me, foe, Trio._rng(["fight", i])).winner == 0:
					n += 1
			row.append([n, kit])
		row.sort()
		table[id] = row
	for id: StringName in IDS:
		t.check(_order(table[id]) != _order(table[&"raider"]), "%s：%s；拾荒者：%s" % [id, table[id], table[&"raider"]])


static func _order(row: Array) -> Array:
	return row.map(func(p: Array) -> String: return p[1])
