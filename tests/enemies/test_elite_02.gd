## ELITE-02：雷鸣山径的收路钱的、冰封渡口的抱炉人（设计稿 docs/plans/2026-12-23-new-map-goals.md「两名精英」）——
## 收路钱的按玩家的现钱加护甲、输了多掉金；抱炉人越打越重，冰属性伤害能把火弄灭
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Elite := preload("res://tests/enemies/test_elite_01.gd")
const TOLL := TollKeeper.ENEMY
const BEARER := &"brazier_bearer"
const SLOT := "elite_02"
const FIGHTS := 60
const TIER := 2
const COINS := 120     # 比胜负时身上的钱：30 点护甲
const WHERE := {TOLL: [&"thunder_ridge", &"thunder_ridge"], BEARER: [&"frozen_ford", &"frozen_ford"]}
const KITS := {
	"剑盾": [["steel_broadsword", Vector2i(0, 0)], ["steel_round_shield", Vector2i(4, 0)]],
	"剑甲": [["steel_broadsword", Vector2i(0, 0)], ["plate_cuirass", Vector2i(4, 0)]],
	"三把淬毒匕首": [["quenched_dagger", Vector2i(0, 0)], ["quenched_dagger", Vector2i(2, 0)], ["quenched_dagger", Vector2i(4, 0)]],
}


static func _foe(c: TestSupport.Content, id: StringName, i: int, coins := COINS) -> CombatantSpec:
	return EnemyKit.spec_of(TollKeeper.charge(Trio._build(c, id, TIER, i)["content"], coins), c.enemies, c.pool, c.items)


static func _armor(spec: CombatantSpec) -> int:
	return int(StatMath.to_float(spec.baseline.total_of(BattleStats.MAX_ARMOR)))


static func run_toll_armor(t: TestCase) -> void:
	t.begin("ELITE-02 · 收路钱的：每带 4 金多 1 点护甲，最多 100；写在这一场的副本里，原内容不动，别的敌人原样")
	var c := Elite._c()
	t.eq([0, 3, 4, 399, 400, 9999].map(func(x: int) -> int: return TollKeeper.armor_of(x)), [0, 0, 1, 99, 100, 100], "现钱 ÷ 4，封顶 100")
	var content: Dictionary = Trio._build(c, TOLL, TIER, 0)["content"]
	var before := content.duplicate(true)
	var bare := _armor(EnemyKit.spec_of(content, c.enemies, c.pool, c.items))
	for coins: int in [0, 90, 400, 2000]:
		t.eq(_armor(_foe(c, TOLL, 0, coins)) - bare, TollKeeper.armor_of(coins), "带 %d 金" % coins)
	TollKeeper.charge(content, 400)
	t.eq(content, before, "节点上的内容没动")
	var raider: Dictionary = Trio._build(c, &"raider", 1, 0)["content"]
	t.check(is_same(TollKeeper.charge(raider, 400), raider), "别的敌人原样")
	t.eq([TollKeeper.extra_of(content), TollKeeper.extra_of(raider)], [15, 0], "只有它多掉 15 金")
	t.eq(TollKeeper.intel(EnemyKit.spec_of(raider, c.enemies, c.pool, c.items)), "", "别的敌人没有这一行")


static func run_toll_prebattle(t: TestCase) -> void:
	t.begin("ELITE-02 · 战前写的护甲就是开战时的护甲：花掉钱立刻变；赢了多得 15 金，节点内容没有留下痕迹")
	var c := Base._content()
	S.cleanup(SLOT)
	var f := Elite._flow(c, &"free_mode", SLOT)
	var r := Elite._begin(f, &"free_mode", 7)
	if r == null:
		t.check(false, "开得了局")
		return
	r.player_baseline = CombatantBaseline.with_hp(100000)
	S.activate(r, &"longsword")
	var node := Elite._any(r, &"elite")
	node.content = Trio._build(c, TOLL, TIER, 0)["content"]
	var before := node.content.duplicate(true)
	r.wallet.earn(210, &"test")
	r.wallet.spend(r.wallet.balance - 210, &"test")
	r.travel.start_at(node.id)
	r.events.pending_battle = {"node": node.id, "type": "elite", "content": node.content, "kind": "node"}
	t.check(StatsStrip.elite_intel(r.events.pending_battle_spec()).contains("现在是 52 点"), "带 210 金：%s" % StatsStrip.elite_intel(r.events.pending_battle_spec()))
	r.wallet.spend(130, &"test")
	var hint := StatsStrip.elite_intel(r.events.pending_battle_spec())
	t.check(hint.contains("现在是 20 点"), "花到 80 金：%s" % hint)
	t.check(StatsStrip.specials_of(r.events.pending_battle_spec()).has(hint), "特殊能力签里也有")
	var shown := _armor(r.events.pending_battle_spec())
	var paid: Array[int] = []
	r.events.rewarded.connect(func(_n: MapNode, amount: int) -> void: paid.append(amount))
	r.events.start_pending_battle()
	t.eq(_armor(EnemyKit.spec_of(r.events.last_battle["content"], c.enemies, c.pool, c.items)), shown, "开战时的护甲和战前写的一样")
	t.eq(int((r.events.last_battle["content"] as Dictionary).get(TollKeeper.KEY, -1)), 20, "按开战那一刻的 80 金算")
	t.check(not node.content.has(TollKeeper.KEY) and node.content.get("base_stats", {}) == before.get("base_stats", {}), "节点内容没有留下痕迹")
	var plain := before.duplicate(true)
	plain["enemy"] = "raider"
	r.events._pay_battle_reward(node, before)
	r.events._pay_battle_reward(node, plain)
	t.eq(paid[-2] - paid[-1], 15, "同样的一场，它多给 15 金（%s）" % str(paid))
	S.cleanup(SLOT)


## 只会定时打冰属性伤害的对手，从 [param first] 秒起每 1 秒一下、共 [param times] 下
static func _icy(first: float, times: int) -> CombatantSpec:
	var spec := BattleCompiler.compile(GridInventory.new(Vector2i(4, 4), 0, false), CompileInput.of(CombatantBaseline.with_hp(90000)))
	for i in times:
		var hit := DealDamage.new()
		hit.damage_type = DamageTypes.ICE
		hit.amount = 1.0
		hit.pure = true
		var every := CooldownCadence.new()
		every.seconds = first + i
		every.use_haste = false
		var once := AbilityRule.new()
		once.trigger = OnSchedule.new()
		once.cadence = every
		once.costs = [UsesCost.new()]
		once.effects = [hit]
		spec.set_rules.append(once)
	return spec


## 火钩每一下（时刻，伤害）
static func _hooks(r: BattleResult) -> Array:
	var out: Array = []
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and DamagePacket.event_is_attack(e):
			out.append([StatMath.to_float(e.time), int(StatMath.to_float(e.get_int(&"raw")))])
	return out


static func _stoked(r: BattleResult) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.get_name(&"buff")) == "brazier_stoked" and e.get_int(&"delta") > 0) \
		.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time))


static func _bearer(c: TestSupport.Content) -> CombatantSpec:
	var spec := _foe(c, BEARER, 0)
	spec.max_hp = StatMath.from_float(90000.0)
	spec.baseline.set_base(BattleStats.MAX_STAMINA, StatMath.from_float(9000.0))
	return spec


static func run_brazier(t: TestCase) -> void:
	t.begin("ELITE-02 · 抱炉人：每 5 秒添一次火，武器伤害 +4，最多 6 次；受 3 次冰属性伤害火灭 5 秒，已加的不退；【寒冷】加不上")
	var c := Elite._c()
	var calm := BattleSim.run(_icy(1.0, 0), _bearer(c), Trio._rng(1), 45.0)
	t.eq(_stoked(calm), [5.0, 10.0, 15.0, 20.0, 25.0, 30.0], "六次就停")
	var hits := _hooks(calm)
	var own := floori(16.0 * c.enemies.enemy(BEARER).damage_scale)     # FOE-EVEN-01
	t.eq([hits[0][1], hits[-1][1]], [own, own + 24], "从 %d 起，六次一共涨 24" % own)
	var doused := BattleSim.run(_icy(6.0, 3), _bearer(c), Trio._rng(1), 30.0)
	var when := _stoked(doused)
	t.eq(when[0], 5.0, "第一次照常")
	t.check(when.size() > 1 and not when.any(func(x: float) -> bool: return x >= 8.0 and x < 13.0), "第 8 秒火灭，到第 13 秒没有添火：%s" % str(when))
	var dark := _hooks(doused).filter(func(h: Array) -> bool: return h[0] > 8.0 and h[0] < 13.0)
	t.check(not dark.is_empty() and dark.all(func(h: Array) -> bool: return h[1] == own + 4), "灭着时停在涨了一次的数，不退也不涨：%s" % str(dark))
	t.eq(_stoked(BattleSim.run(_icy(6.0, 2), _bearer(c), Trio._rng(1), 30.0)), [5.0, 10.0, 15.0, 20.0, 25.0, 30.0], "只受 2 次：不灭")
	var cold := _icy(1.0, 0)
	var give := ApplyStatus.new()
	give.target = CombatEffect.Target.OPPONENT
	give.buff = load(ContentPaths.asset_file("buffs", "chill"))
	give.stacks = 3
	var rule := AbilityRule.new()
	rule.trigger = OnBattleStart.new()
	rule.cadence = Always.new()
	rule.effects = [give]
	cold.set_rules.append(rule)
	var chilled := func(foe: CombatantSpec) -> int: return BattleSim.run(cold, foe, Trio._rng(1), 5.0).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.get_name(&"buff")) == "chill" and e.get_int(&"delta") > 0).size()
	t.eq(chilled.call(_bearer(c)), 0, "抱炉人不会得到【寒冷】")
	t.check(chilled.call(_foe(c, TOLL, 0)) > 0, "同一下加在别人身上就有")
	var lines := "\n".join(StatsStrip.specials_of(_bearer(c)))
	t.check(lines.contains("每 5 秒添一次火") and lines.contains("火灭 5 秒") and lines.contains("免疫寒冷"), "战前写着火盆：%s" % lines)


static func run_loadout(t: TestCase) -> void:
	t.begin("ELITE-02 · 四个档位的配装：招牌在身上，都摆得下，没有多余的武器；铁尺、火钩不进随机来源，说明留空")
	var c := Elite._c()
	var want := {TOLL: "toll_ruler", BEARER: "brazier_hook"}
	for id: StringName in WHERE:
		var bad: Array = []
		for tier in 4:
			for i in 15:
				var built := Trio._build(c, id, tier, i)
				var arms := Trio._ids(built["content"]).filter(func(x: String) -> bool: return c.items.get_def(StringName(x)).has_tag(&"weapon"))
				if arms != [want[id]] or not EnemyKit.unplaced_items(built["content"], c.items).is_empty():
					bad.append([tier, i, arms])
		t.eq(bad, [], "%s" % id)
		var def := c.items.get_def(StringName(String(want[id])))
		t.check(def.has_tag(&"no_random_source") and def.description == "", String(want[id]))


static func _wins(t: TestCase, c: TestSupport.Content, id: StringName, kit: Array, coins := COINS) -> int:
	var me := Elite._me(Elite._board(t, c, kit), 330.0)     # FOE-EVEN-01：走完一张主图的身子
	var w := 0
	for i in FIGHTS:
		w += 1 if BattleSim.run(me, _foe(c, id, i, coins), Trio._rng(["fight", i])).winner == 0 else 0
	return w


static func run_wins(t: TestCase) -> void:
	t.begin("ELITE-02 · 三套行装各打 60 场：每名至少两套有得赢，两名的高低顺序不同；钱带得多，收路钱的更难打")
	var c := Elite._c()
	var orders := {}
	for id: StringName in WHERE:
		var got := {}
		for kit: String in KITS:
			got[kit] = _wins(t, c, id, KITS[kit])
		t.check(got.values().filter(func(w: int) -> bool: return w > 0).size() >= 2, "%s：%s" % [id, str(got)])
		var order := got.keys()
		order.sort_custom(func(a: String, b: String) -> bool: return int(got[a]) > int(got[b]))
		orders[str(order)] = str(got)
		print("ELITE-02 %s：%s" % [id, str(got)])
	t.eq(orders.size(), 2, "两种顺序：%s" % str(orders))
	var poor := 0
	var rich := 0
	for kit: String in KITS:
		poor += _wins(t, c, TOLL, KITS[kit], 0)
		rich += _wins(t, c, TOLL, KITS[kit], 400)
	t.check(poor > rich, "空着钱袋赢 %d，带 400 金赢 %d" % [poor, rich])


static func run_map(t: TestCase) -> void:
	t.begin("ELITE-02 · 各在自己那张图的精英点，别处没有；拿掉这一行重开同一种子，普通点不变；读档不换人")
	Elite.check_map(t, WHERE, SLOT)


static func run_trip(t: TestCase) -> void:
	t.begin("ELITE-02 · 从开局走到那个精英点：战前写的护甲 = 开战时的护甲，打赢入账，走到撤离点结算")
	var c := Base._content()
	for id: StringName in WHERE:
		var done := ""
		for run_seed: int in ([33, 52, 3] if id == TOLL else [9, 1, 2]) + range(60, 90):
			if done != "":
				break
			S.cleanup(SLOT)
			var f := Elite._flow(c, WHERE[id][0], SLOT)
			var r := Elite._begin(f, WHERE[id][0], run_seed, 1 if id == TOLL else 0)     # 山径从第二个入口进，那边走得到免费撤离点
			if r == null:
				continue
			r.player_baseline = CombatantBaseline.with_hp(10000.0)     # 只看遇到、入账与结算，不让人先倒下
			S.activate(r, &"quenched_dagger")
			r.wallet.earn(150, &"test")
			var paid := {}
			r.events.rewarded.connect(func(n: MapNode, amount: int) -> void: paid[n.id] = amount)
			for n in r.map.node_ids():
				var node := r.map.get_node(n)
				if String(node.content.get("enemy", "")) != String(id) or Trio._exit(r, n) < 0:
					continue
				if not S.walk_to(f, n, GameFlow.Screen.PREBATTLE) or f.screen != GameFlow.Screen.PREBATTLE:
					break
				var coins := r.wallet.balance
				var hint := StatsStrip.elite_intel(r.events.pending_battle_spec())
				f.start_battle()
				var fought := int((r.events.last_battle["content"] as Dictionary).get(TollKeeper.KEY, -1))
				S.settle(f)
				if not paid.has(n):
					break
				if id == TOLL:
					t.eq([fought, hint.contains("现在是 %d 点" % TollKeeper.armor_of(coins))], [TollKeeper.armor_of(coins), true], "带 %d 金：战前写的和开战时一样" % coins)
				var out := Trio._exit(r, r.travel.current_id)
				if out < 0 or not S.walk_to(f, out) or (not r.is_over() and not f.extract()):
					break
				S.settle(f)
				if f.result != null and f.result.outcome == &"extracted":
					done = "种子 %d、%d 号点，带 %d 金，护甲 +%d，打赢得 %d 金，撤离结算" % [run_seed, n, coins, maxi(fought, 0), paid[n]]
				break
		t.check(done != "", "%s：%s" % [id, done])
		print("ELITE-02 走一趟 %s：%s" % [id, done])
	S.cleanup(SLOT)
